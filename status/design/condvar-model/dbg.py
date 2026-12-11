import sys
names=sys.argv[1:]; sys.argv=sys.argv[:1]
from table import *
o=dict(base); o.update(V['ticket'])
for k,x in o.items(): setattr(Opts,k,x)
prog=Q[names[0]]
d=Driver(prog).explore()
g,oo,pj,n=brute(prog)
for st in ('complete','deadlock'):
    miss=g[st]-set(d.graphs[st])
    for c in sorted(miss,key=str)[:int(names[1]) if len(names)>1 else 3]:
        print('missed',st)
        for t,x in enumerate(c):
            print('  T%d'%t)
            for i,ev in enumerate(x): print('     %d %s'%(i,ev))
