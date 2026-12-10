import json, os, shlex, subprocess, sys, time, random
from concurrent.futures import ThreadPoolExecutor
S='/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/review3/pass/real'
B='/home/bdemsky/mc/benchmarks/src/'
random.seed(7)
jobs=[]
for p,n in [('mooncake/build-c11',25),('arangodb/build-c11',25),('clickhouse/build-c11',25),('pcsx2/build-c11',10),('qgc/build-c11',8)]:
    try: d=json.load(open(B+p+'/compile_commands.json'))
    except Exception as e: print(p,e); continue
    cand=[]
    for c in d:
        f=c['file']
        try: t=open(f,errors='ignore').read()
        except OSError: continue
        if len(t) < 400000 and ('compare_exchange' in t or 'fetch_add' in t or '_mm_pause' in t or 'memory_order' in t):
            cand.append(c)
    random.shuffle(cand)
    jobs += [(p,c) for c in cand[:n]]
def run(j):
    p,c=j
    args = shlex.split(c['command']) if 'command' in c else list(c['arguments'])
    out=[]; i=0
    while i < len(args):
        if args[i]=='-o': out += ['-o', os.path.join(S, 'o%d.o' % (hash(c['file']) & 0xffffff))]; i+=2; continue
        if args[i] in ('-MF','-MT','-MQ'): i+=2; continue
        if args[i] in ('-MD','-MMD'): i+=1; continue
        out.append(args[i]); i+=1
    env=dict(os.environ); env['CDSPASS_PLUGIN']='/home/bdemsky/mc/benchmarks/wt-review3-llvm/build/libCDSPass.so'
    env['C11TESTER_DIR']='/home/bdemsky/mc/benchmarks/wt-review3'
    t=time.time()
    try:
        r=subprocess.run(out,cwd=c['directory'],env=env,capture_output=True,text=True,timeout=900)
        rc=r.returncode; err=r.stderr
    except subprocess.TimeoutExpired:
        rc=-9; err='TIMEOUT'
    dt=time.time()-t
    try: os.unlink(out[out.index('-o')+1])
    except Exception: pass
    bad = rc!=0
    kind = 'ok'
    if bad:
        kind = 'PASSFAIL' if any(k in err for k in ('CDSPass','Stack dump','LLVM ERROR','does not dominate','TIMEOUT','PLEASE submit')) else 'srcfail'
    return '%s %.1fs %s\n%s' % (kind, dt, c['file'], ('' if not bad else err[-600:]+'\n'))
with ThreadPoolExecutor(3) as ex:
    for r in ex.map(run, jobs):
        print(r, end='', flush=True)
print('done')
