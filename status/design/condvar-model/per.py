import sys
names=sys.argv[1:]; sys.argv=sys.argv[:1]
from table import *
import sim
def brute2(prog):
    ch=Chooser(); per=defaultdict(set); perp=defaultdict(set)
    while True:
        ex=Exec(None,prog,Frame(),None,ch).run()
        k=(ex.status(),tuple(sorted(ex.shared.items())),tuple(t for t in range(ex.nth) if not ex.done[t]))
        per[k].add(ex.canon()); perp[k].add(pthread_view(ex))
        if not ch.nextseq(): break
    return per,perp
for n in names:
    for k,x in base.items(): setattr(Opts,k,x)
    per,perp=brute2(Q[n])
    print(n)
    for k in sorted(per,key=str):
        print('   %-70s graphs(3.3 encoding)=%d  pthread-level=%d'%(str(k),len(per[k]),len(perp[k])))
