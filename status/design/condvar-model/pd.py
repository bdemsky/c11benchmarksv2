import sys
from table import *
def P(sh):
    yield ('signal',C2)
def Qw(sh):
    yield ('lock',M); yield ('wait',C2,M); sh['q']=1; yield ('unlock',M)
Q['pd']=[P,waiter(1),waiter(2),signaller(locked=False),Qw]
for v in ('spec','pick_del','lazy_ns','ticket'):
    o=dict(base); o.update(V[v])
    check('pd/'+v, Q['pd'], **o)
