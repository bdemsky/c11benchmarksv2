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
for v in ('spec','lazy_ns','ticket'):
    o=dict(base); o.update(V[v])
    check('gp/'+v, Q['gp'], **o)
for n in ('c_2thr','t1u','twocv','nowaiter','au','t2u'):
    o=dict(base); o.update(V['lazy_ns']); check(n+'/lazy_ns', Q[n], **o)
