import sys
var,name,k=sys.argv[1],sys.argv[2],int(sys.argv[3]); sys.argv=sys.argv[:1]
from table import *
o=dict(base); o.update(V[var])
for kk,x in o.items(): setattr(Opts,kk,x)
prog=Q[name]
d=Driver(prog).explore()
g,oo,pj,n=brute(prog)
for st in ('complete','deadlock'):
    miss=g[st]-set(d.graphs[st])
    for c in sorted(miss,key=str)[:k]:
        print('missed',st)
        for t,x in enumerate(c):
            print('  T%d: '%t+' '.join('%d:%s%s%s'%(i,ev[0],ev[1][0]+str(ev[1][1]),('<-'+str(ev[3]).replace(' ','')+'('+ev[2]+')') if ev[0]=='R' else ('' if ev[2] is None else '[pick %s]'%ev[2])) for i,ev in enumerate(x)))
