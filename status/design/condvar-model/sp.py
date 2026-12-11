import sys
names=sys.argv[2:]; var=sys.argv[1]; sys.argv=sys.argv[:1]
from table import *
def e_assert(sh):   # if-not-while with an assertion after the wait
    yield ('lock',M)
    if not sh.get('ready'):
        yield ('wait',C,M)
        if not sh.get('ready'): sh['bad']=1
    yield ('unlock',M)
def e_set(sh):
    yield ('lock',M); sh['ready']=1; yield ('signal',C); yield ('unlock',M)
Q['ea']=[e_assert,e_set]
for n in names:
    o=dict(base); o.update(V[var])
    d=check(n+'/'+var, Q[n], **o)
