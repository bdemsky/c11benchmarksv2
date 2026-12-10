import subprocess, sys, os
src=sys.argv[1]; out=os.path.abspath(sys.argv[2])
HERE=os.path.dirname(os.path.abspath(__file__))
def bad(ls):
    open(out,'w').write('\n'.join(ls))
    r=subprocess.run(['python3',HERE+'/compare.py','--timeout','120',out],capture_output=True,text=True).stdout
    return r.startswith('DIFF')
lines=open(src).read().split('\n')
assert bad(lines)
changed=True
while changed:
    changed=False
    for i in range(len(lines)):
        if not lines[i].startswith('  ') or 'return' in lines[i] or 'pthread_create' in lines[i] or 'pthread_join' in lines[i] or 'atomic_load(&v[0])' in lines[i]: continue
        cand=lines[:i]+lines[i+1:]
        if bad(cand):
            lines=cand; changed=True; break
open(out,'w').write('\n'.join(lines)); print('\n'.join(lines))
