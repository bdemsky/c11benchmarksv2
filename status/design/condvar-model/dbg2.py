import sys
VB=int(sys.argv[1]) if len(sys.argv)>1 else 0; sys.argv=sys.argv[:1]
from table import *
Q['tw']=[twaiter,waiter(2)]
o=dict(base); o.update(V['ticket']); o['verbose']=VB
check('tw/ticket',Q['tw'],**o)
