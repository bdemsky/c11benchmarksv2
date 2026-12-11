from sim import *
import sys
from progs import *
def cv3():
    def cv3_w1(sh):
        yield ('lock',M); sh['waiting']=sh.get('waiting',0)+1; yield ('wait',C,M); sh['woke1']=1; yield ('unlock',M)
    def cv3_w2(sh):
        yield ('lock',M); sh['waiting']=sh.get('waiting',0)+1; yield ('wait',C,M); sh['woke2']=1
        if not sh.get('woke1'): yield ('bug','woke2 without woke1')
        yield ('unlock',M)
    def cv3_n(sh):
        yield ('lock',M)
        if sh.get('waiting')==2: yield ('signal',C)
        yield ('unlock',M)
    return [cv3_w1,cv3_w2,cv3_n]
def twaiter(sh):
    yield ('lock',M); r=yield ('timedwait',C,M); sh['r']=r; yield ('unlock',M)
def consumer(sh):
    yield ('lock',M)
    while sh.get('items',0)==0:
        yield ('wait',C,M)
    sh['items']-=1; sh['got']=sh.get('got',0)+1
    yield ('unlock',M)
def producer(sh):
    yield ('lock',M); sh['items']=sh.get('items',0)+1; yield ('signal',C); yield ('unlock',M)
def wake2(sh):
    yield ('lock',M); yield ('signal',C); yield ('signal',C); yield ('unlock',M)
P={'a':[waiter(1),waiter(2),signaller()], 'b':[waiter(1),waiter(2),signaller(kind='broadcast')], 'cv3':cv3(),
   't2':[twaiter,waiter(2),signaller()], 't2u':[twaiter,waiter(2),signaller(locked=False)],
   'd22':[consumer,consumer,producer,producer], 'w3s2':[waiter(1),waiter(2),waiter(3),wake2],
   'au':[waiter(1),waiter(2),signaller(locked=False)], 'c':[waiter(1),signaller(locked=False,n=2)]}
base=dict(pick_deletable=False,spur_budget=0,ticket=False,nostale=False,eager=True,park=False,picks_first=True,ghost_picks=True,spurious=False)
V={'spec':{}, 'picks_after':dict(picks_first=False), 'no_ghost_picks':dict(ghost_picks=False),
   'lazy':dict(eager=False), 'park':dict(park=True), 'lazy_park':dict(eager=False,park=True),'lazy_ns':dict(eager=False,nostale=True),'eager_ns':dict(nostale=True),'ticket':dict(ticket=True,eager=False),'pick_del':dict(pick_deletable=True),'spur_flag':dict(eager=False,nostale=True,spurious=True)}
if __name__=='__main__':
  for v in sys.argv[1].split(','):
    for p in sys.argv[2].split(','):
        o=dict(base); o.update(V[v])
        check('%s/%s'%(p,v), P[p], **o)
