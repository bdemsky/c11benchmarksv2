import sys
sys.argv=[sys.argv[0]]+sys.argv[1:]
names=sys.argv[1:]; sys.argv=sys.argv[:1]
from table import *
for n in names:
    o=dict(base); o.update(V['ticket'])
    check(n+'/ticket', Q[n], **o)
