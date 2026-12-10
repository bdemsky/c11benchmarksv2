import subprocess, sys, re, os
src=sys.argv[1]; out=sys.argv[2]
def counts(path):
    g=subprocess.run(['./gm.sh',path],capture_output=True,text=True).stdout
    m=re.search(r'complete executions explored: (\d+)',g)
    if not m or 'No errors' not in g: return None
    c=subprocess.run(['./run.sh',path],capture_output=True,text=True).stdout
    m2=re.search(r'TruSt: complete executions: (\d+)',c)
    if not m2: return (int(m.group(1)),-1)
    return (int(m.group(1)),int(m2.group(1)))
lines=open(src).read().split('\n')
def bad(ls):
    open(out,'w').write('\n'.join(ls))
    r=counts(out)
    return r is not None and r[0]!=r[1]
assert bad(lines)
changed=True
while changed:
    changed=False
    for i in range(len(lines)):
        if not lines[i].startswith('  ') or 'return' in lines[i] or 'pthread_create' in lines[i]: continue
        cand=lines[:i]+lines[i+1:]
        if bad(cand):
            lines=cand; changed=True; break
open(out,'w').write('\n'.join(lines)); print('\n'.join(lines)); print(counts(out))
