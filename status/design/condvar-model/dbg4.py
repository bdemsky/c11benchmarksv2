import sys
from table import *
o=dict(base); o['verbose']=3
for k,x in o.items(): setattr(Opts,k,x)
d=Driver(Q['cv3']).explore(limit=12)
