#!/usr/bin/env python3
# Differential test: pthread primitive encodings vs. an explicit-state reference.
import random, sys, os, subprocess, re
C11='/home/bdemsky/mc/benchmarks/wt-review3'
PLUG='/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so'
OPS_NEW=['semtw','mtl','twaitp','pollf','setf','bar','once']
OPS_ALL=['inc','waitp','wait','sig_in','sig_out','bc_in','bc_out','semw','semp','semt','rd','wr','trywr','tryl','rdg']
def gen(rng, kinds):
    nt=rng.choice([2,3,3])
    return [[rng.choice(kinds) for _ in range(rng.randint(1,2 if nt==3 else 3))] for _ in range(nt)], rng.randint(0,1)
# micro code
def compile_thread(ops):
    code=[]
    for op in ops:
        b=len(code)
        if op=='inc': code+=[('lock',),('addg',1),('unlock',)]
        elif op=='waitp': code+=[('lock',),('jge1',b+6),('wait',),('woken',),('lock',),('jmp',b+1),('addg',-1),('unlock',)]
        elif op=='wait': code+=[('lock',),('wait',),('woken',),('lock',),('unlock',)]
        elif op=='sig_in': code+=[('lock',),('addg',1),('signal',),('unlock',)]
        elif op=='sig_out': code+=[('signal',)]
        elif op=='bc_in': code+=[('lock',),('addg',1),('broadcast',),('unlock',)]
        elif op=='bc_out': code+=[('broadcast',)]
        elif op=='semw': code+=[('semw',)]
        elif op=='semp': code+=[('semp',)]
        elif op=='semt': code+=[('semt',)]
        elif op=='rd': code+=[('rdlock',),('rh',),('rdunlock',)]
        elif op=='wr': code+=[('wrlock',),('addh',1),('wrunlock',)]
        elif op=='trywr': code+=[('trywr',b+3),('addh',2),('wrunlock',)]
        elif op=='tryl': code+=[('tryl',b+3),('addg',2),('unlock',)]
        elif op=='rdg': code+=[('lock',),('rg',),('unlock',)]
        elif op=='semtw': code+=[('semt',)]
        elif op=='mtl': code+=[('tryl',b+3),('addg',2),('unlock',)]
        elif op=='twaitp': code+=[('lock',),('jge1',b+6),('wait',),('twoken',b+8),('lock',),('jmp',b+1),('addg',-1),('jmp',b+11),('lock',),('jge1',b+6),('rset',2,1),('unlock',)]
        elif op=='pollf': code+=[('pollf',)]
        elif op=='setf': code+=[('setf',)]
        elif op=='bar': code+=[('barin',),('barout',)]
        elif op=='once': code+=[('once',)]
    return code
def cgen(prog, sem0):
    s='#include <pthread.h>\n#include <semaphore.h>\n#include <stdio.h>\n#include <stdatomic.h>\n#include <time.h>\n#include <unistd.h>\n'
    s+='pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;\nint g, h, k; atomic_int flag; pthread_barrier_t bar; pthread_once_t once = PTHREAD_ONCE_INIT;\nvoid initf(void){ k += 1; }\n#define TS struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec += 1;\n'
    for t,ops in enumerate(prog):
        s+='void *t%d(void *a){ long r = 0;\n'%t
        for op in ops:
            s+={'inc':' pthread_mutex_lock(&m); g += 1; pthread_mutex_unlock(&m);',
                'waitp':' pthread_mutex_lock(&m); while (g < 1) pthread_cond_wait(&c,&m); g -= 1; pthread_mutex_unlock(&m);',
                'wait':' pthread_mutex_lock(&m); pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m);',
                'sig_in':' pthread_mutex_lock(&m); g += 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);',
                'sig_out':' pthread_cond_signal(&c);',
                'bc_in':' pthread_mutex_lock(&m); g += 1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m);',
                'bc_out':' pthread_cond_broadcast(&c);',
                'semw':' sem_wait(&s);','semp':' sem_post(&s);',
                'semt':' r = r*2 + (sem_trywait(&s)==0);',
                'rd':' pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);',
                'wr':' pthread_rwlock_wrlock(&rw); h += 1; pthread_rwlock_unlock(&rw);',
                'trywr':' if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;',
                'tryl':' if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;',
                'semtw':' { TS r = r*2 + (sem_timedwait(&s,&ts)==0); }',
                'mtl':' { TS if (pthread_mutex_timedlock(&m,&ts)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1; }',
                'twaitp':' pthread_mutex_lock(&m); while (g < 1) { TS if (pthread_cond_timedwait(&c,&m,&ts)) break; } if (g >= 1) g -= 1; else r = r*2 + 1; pthread_mutex_unlock(&m);',
                'pollf':' while (!atomic_load(&flag)) usleep(100);',
                'setf':' atomic_store(&flag, 1);',
                'bar':' r = r*2 + (pthread_barrier_wait(&bar) != 0);',
                'once':' pthread_once(&once, initf);',
                'rdg':' pthread_mutex_lock(&m); r = r*4 + g; pthread_mutex_unlock(&m);'}[op]+'\n'
        s+=' return (void *)r; }\n'
    n=len(prog)
    s+='int main(){ pthread_t p[%d]; void *r[%d]; sem_init(&s,0,%d); pthread_barrier_init(&bar,0,2);\n'%(n,n,sem0)
    for t in range(1,n): s+=' pthread_create(&p[%d],0,t%d,0);'%(t,t)
    s+=' r[0] = t0(0);'
    for t in range(1,n): s+=' pthread_join(p[%d],&r[%d]);'%(t,t)
    s+='\n dprintf(2, "OUT %d %d %d'+' %ld'*n+'\\n", g, h, k'+''.join(', (long)r[%d]'%t for t in range(n))+'); return 0; }\n'
    return s
def explore(prog, sem0):
    codes=[compile_thread(o) for o in prog]; n=len(prog)
    init=(tuple([0]*n), tuple([0]*n), 0, 0, -1, frozenset(), frozenset(), sem0, 0, -1, (0,0,0,tuple([0]*n)))
    seen={init}; stack=[init]; outs=set(); dl=False
    while stack:
        st=stack.pop()
        pcs,rs,g,h,mo,wt,sg,sem,rdc,wrt,xx=st; flag,arr,onc,bold=xx
        succ=[]
        for t in range(n):
            pc=pcs[t]
            if pc>=len(codes[t]): continue
            ins=codes[t][pc]; k=ins[0]
            def mk(npc=None, rs_=None, g_=None, h_=None, mo_=None, wt_=None, sg_=None, sem_=None, rdc_=None, wrt_=None, xx_=None):
                p=list(pcs); p[t]=pc+1 if npc is None else npc
                return (tuple(p), rs if rs_ is None else rs_, g if g_ is None else g_, h if h_ is None else h_,
                        mo if mo_ is None else mo_, wt if wt_ is None else wt_, sg if sg_ is None else sg_,
                        sem if sem_ is None else sem_, rdc if rdc_ is None else rdc_, wrt if wrt_ is None else wrt_, xx if xx_ is None else xx_)
            def setr(v):
                r=list(rs); r[t]=v; return tuple(r)
            if k=='lock':
                if mo==-1: succ.append(mk(mo_=t))
            elif k=='unlock': succ.append(mk(mo_=-1))
            elif k=='addg': succ.append(mk(g_=g+ins[1]))
            elif k=='addh': succ.append(mk(h_=h+ins[1]))
            elif k=='jge1': succ.append(mk(npc=ins[1] if g>=1 else pc+1))
            elif k=='jmp': succ.append(mk(npc=ins[1]))
            elif k=='wait': succ.append(mk(mo_=-1, wt_=wt|{t}))
            elif k=='woken':
                if t in sg: succ.append(mk(sg_=sg-{t}))
            elif k=='signal':
                if not wt: succ.append(mk())
                for w in wt: succ.append(mk(wt_=wt-{w}, sg_=sg|{w}))
            elif k=='broadcast': succ.append(mk(wt_=frozenset(), sg_=sg|wt))
            elif k=='semw':
                if sem>0: succ.append(mk(sem_=sem-1))
            elif k=='semp': succ.append(mk(sem_=sem+1))
            elif k=='semt':
                if sem>0: succ.append(mk(sem_=sem-1, rs_=setr(rs[t]*2+1)))
                else: succ.append(mk(rs_=setr(rs[t]*2)))
            elif k=='rdlock':
                if wrt==-1: succ.append(mk(rdc_=rdc+1))
            elif k=='rdunlock': succ.append(mk(rdc_=rdc-1))
            elif k=='wrlock':
                if wrt==-1 and rdc==0: succ.append(mk(wrt_=t))
            elif k=='wrunlock': succ.append(mk(wrt_=-1))
            elif k=='trywr':
                if wrt==-1 and rdc==0: succ.append(mk(wrt_=t))
                else: succ.append(mk(npc=ins[1], rs_=setr(rs[t]*3+2)))
            elif k=='tryl':
                if mo==-1: succ.append(mk(mo_=t))
                else: succ.append(mk(npc=ins[1], rs_=setr(rs[t]*2+1)))
            elif k=='twoken':
                if t in sg: succ.append(mk(sg_=sg-{t}))
                if t in wt: succ.append(mk(npc=ins[1], wt_=wt-{t}))
            elif k=='rset': succ.append(mk(rs_=setr(rs[t]*ins[1]+ins[2])))
            elif k=='pollf':
                if flag: succ.append(mk())
            elif k=='setf': succ.append(mk(xx_=(1,arr,onc,bold)))
            elif k=='barin':
                bo=list(bold); bo[t]=arr; succ.append(mk(xx_=(flag,arr+1,onc,tuple(bo))))
            elif k=='barout':
                if bold[t]//2 < arr//2: succ.append(mk(rs_=setr(rs[t]*2+(1 if bold[t]%2==0 else 0))))
            elif k=='once': succ.append(mk(xx_=(flag,arr,1,bold)))
            elif k=='rh': succ.append(mk(rs_=setr(rs[t]*3+h)))
            elif k=='rg': succ.append(mk(rs_=setr(rs[t]*4+g)))
        if not succ:
            if all(pcs[t]>=len(codes[t]) for t in range(n)):
                outs.add('OUT %d %d %d '%(g,h,onc)+' '.join(str(x) for x in rs))
            else: dl=True
        for s2 in succ:
            if s2 not in seen: seen.add(s2); stack.append(s2)
    return outs, dl
def run(exe, opts, tmo):
    env=dict(os.environ); env['LD_LIBRARY_PATH']=C11; env['C11TESTER']=opts
    try:
        p=subprocess.run(['timeout','-s','KILL',str(tmo),exe],capture_output=True,text=True,env=env,errors='replace')
    except Exception as e: return None
    out=p.stdout+p.stderr
    if p.returncode==137: return 'TIMEOUT'
    return out, p.returncode
def main():
    seed=int(sys.argv[1]); n=int(sys.argv[2]); kinds=sys.argv[3].split(',') if len(sys.argv)>3 else OPS_ALL
    wd=sys.argv[4] if len(sys.argv)>4 else '.'
    rng=random.Random(seed)
    for i in range(n):
        prog,sem0=gen(rng,kinds)
        outs,dl=explore(prog,sem0)
        name='%s/r%d_%03d'%(wd,seed,i)
        open(name+'.c','w').write('// '+repr(prog)+' sem0=%d\n// ref: dl=%s outs=%s\n'%(sem0,dl,sorted(outs))+cgen(prog,sem0))
        cc=subprocess.run(['clang-21','-I',C11+'/test/trust/shim','-include',C11+'/test/trust/shim/genmc.h','-I',C11+'/include','-O1','-g','-fpass-plugin='+PLUG,name+'.c','-o',name+'.exe','-L'+C11,'-lmodel','-lpthread','-Wno-everything'],capture_output=True,text=True)
        if cc.returncode: print('COMPILE FAIL',name,cc.stderr[:300]); continue
        msgs=[]
        r=run(name+'.exe','-G',60)
        if r=='TIMEOUT': msgs.append('g: TIMEOUT')
        else:
            out,rc=r
            gouts=set(l for l in out.splitlines() if l.startswith('OUT'))
            gdl='Deadlock detected' in out
            other=[l for l in out.splitlines() if '[BUG]' in l and 'Deadlock' not in l]
            m=re.search(r'TruSt: complete executions: (\d+)',out)
            if not m: msgs.append('g: CRASH rc=%d %s'%(rc,out[-300:]))
            if other: msgs.append('g: bug '+other[0])
            if 'INCOMPLETE' in out or 'DUPLICATE' in out or 'LOST' in out: msgs.append('g: '+' '.join(l for l in out.splitlines() if 'INCOMPLETE' in l or 'DUPLICATE' in l or 'LOST' in l)[:200])
            if gouts-outs: msgs.append('g: EXTRA outcomes %s'%sorted(gouts-outs))
            if outs-gouts: msgs.append('g: MISSING outcomes %s'%sorted(outs-gouts))
            if gdl!=dl: msgs.append('g: deadlock g=%s ref=%s'%(gdl,dl))
        if not dl:
            r=run(name+'.exe','-x 150',60)
            if r=='TIMEOUT': msgs.append('fuzz: TIMEOUT')
            else:
                out,rc=r
                fouts=set(l for l in out.splitlines() if l.startswith('OUT'))
                bugs=[l for l in out.splitlines() if '[BUG]' in l]
                if bugs: msgs.append('fuzz: bug '+bugs[0])
                if fouts-outs and 'wait' not in sum(prog,[]): msgs.append('fuzz: EXTRA outcomes %s'%sorted(fouts-outs))
                if 'Number of buggy executions' not in out: msgs.append('fuzz: CRASH rc=%d'%rc)
        print(('OK   ' if not msgs else 'DIFF ')+name+' '+repr(prog)+' sem0=%d dl=%s nouts=%d '%(sem0,dl,len(outs))+' | '.join(msgs)); sys.stdout.flush()
        if not msgs:
            os.remove(name+'.exe')
main()
