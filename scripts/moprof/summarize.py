#!/usr/bin/env python3
# Usage: summarize.py LOGDIR  -> markdown table rows from logs/NAME-{old,new}.log
import re, sys, os, glob
d = sys.argv[1]
def parse(p):
    rows = []; txt = open(p, errors='replace').read()
    for m in re.finditer(r'^MOPROF (.*)$', txt, re.M):
        f = dict(kv.split('=', 1) for kv in m.group(1).split())
        r = {'total': float(f['total_Gcyc'])}
        for k, v in f.items():
            if k != 'total_Gcyc': r[k] = float(v.split('%')[0])
        rows.append(r)
    races = len(re.findall(r'Data race', txt))
    bugs = len(re.findall(r'\[BUG\]', txt))
    buggy = sum(int(x) for x in re.findall(r'Number of buggy executions: (\d+)', txt))
    segv = len(re.findall(r'SIGSEGV|Segmentation|exited with status', txt))
    jr = re.findall(r'JOBEND rc=(\d+) wall=([\d.]+)', txt)
    return rows, races, bugs, buggy, segv, jr
mean = lambda xs: sum(xs)/len(xs) if xs else float('nan')
names = sorted({os.path.basename(p).rsplit('-', 1)[0] for p in glob.glob(d + '/*-old.log')})
print('| workload | execs old/new | Gcyc/exec OLD | NEW | speedup | process_read | wouldCycle | addNodeEdge | checkReachable | races old/new | [BUG] old/new | buggy execs old/new | rc old/new |')
print('|---|---|---|---|---|---|---|---|---|---|---|---|---|')
for n in names:
    o = parse(f'{d}/{n}-old.log'); nw = parse(f'{d}/{n}-new.log') if os.path.exists(f'{d}/{n}-new.log') else ([],0,0,0,0,[])
    ro, rn = o[0], nw[0]
    to, tn = mean([r['total'] for r in ro]), mean([r['total'] for r in rn])
    w = lambda r, k: mean([x[k] for x in r])
    rc = lambda j: j[0][0] if j else '-'
    print(f"| {n} | {len(ro)}/{len(rn)} | {to:.4g} | {tn:.4g} | {to/tn:.2f}x | {w(ro,'process_read'):.1f}% | {w(ro,'wouldCycle'):.1f}% | {w(ro,'addNodeEdge'):.1f}% | {w(ro,'checkReachable'):.1f}% | {o[1]}/{nw[1]} | {o[2]}/{nw[2]} | {o[3]}/{nw[3]} | {rc(o[5])}/{rc(nw[5])} |")
