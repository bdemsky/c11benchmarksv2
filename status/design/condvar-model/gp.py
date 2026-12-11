import sys
from table import *
def t0(sh):
    yield ('lock',M); sh['go']=1; r=yield ('timedwait',C,M); sh['r0']=r; yield ('unlock',M)
def t1(sh):
    yield ('lock',M)
    if sh.get('go'):
        yield ('wait',C,M); sh['seen']=sh.get('x',0)
    yield ('unlock',M)
def t2(sh):
    yield ('signal',C); yield ('lock',M); sh['x']=1; yield ('unlock',M); yield ('signal',C)
Q['gp']=[t0,t1,t2]
for v in ('spec','no_ghost_picks'):
    o=dict(base); o.update(V[v])
    for k,x in o.items(): setattr(Opts,k,x)
    d=Driver(Q['gp']).explore(); d.report('gp/'+v)
    tgt=[k for k in d.outcomes if dict(k[1]).get('r0')=='ok' and dict(k[1]).get('seen')==0]
    print('   outcome r0=ok & seen=0:', 'FOUND' if tgt else 'MISSED', ' (non-blocked outcomes: %d)'%len([k for k in d.outcomes if k[0]!='blocked']))
g,o,pj,n=brute(Q['gp'])
print('brute: outcomes', len(o), 'target present:', any(dict(k[1]).get('r0')=='ok' and dict(k[1]).get('seen')==0 for k in o), 'graphs', len(g['complete']), len(g['deadlock']))
