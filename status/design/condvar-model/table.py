from sim import *
from variants import *
import progs, sys
def e_waiter(sh):
    yield ('lock',M); ready=sh.get('ready'); yield ('unlock',M)
    if not ready:
        yield ('lock',M); yield ('wait',C,M); yield ('unlock',M)
    sh['done']=1
def e_setter(sh):
    yield ('lock',M); sh['ready']=1; yield ('unlock',M); yield ('signal',C)
def e2_consumer(sh):
    yield ('lock',M)
    if sh.get('items',0)==0:
        yield ('wait',C,M)
    if sh.get('items',0)==0: sh['underflow']=1
    else: sh['items']-=1
    yield ('unlock',M)
def w_on(c,i):
    def f(sh):
        yield ('lock',M); yield ('wait',c,M); sh['woke%d'%i]=1; yield ('unlock',M)
    return f
def s_on(c):
    def f(sh):
        yield ('lock',M); yield ('signal',c); yield ('unlock',M)
    return f
Q=dict(P)
Q.update({'c_unlocked':[waiter(1),signaller(locked=False,n=2)], 'c_locked':[waiter(1),signaller(locked=True,n=2)],
  'c_2thr':[waiter(1),signaller(locked=False),signaller(locked=False)],
  'd11':[consumer,producer],'d21':[consumer,consumer,producer],'e':[e_waiter,e_setter],'e2':[e2_consumer,e2_consumer,producer,producer],
  't1':[twaiter,signaller()],'t1u':[twaiter,signaller(locked=False)],'twocv':[w_on(C,1),w_on(C2,2),s_on(C),s_on(C2)],
  'nowaiter':[signaller(),signaller(kind='broadcast')]})
def row(name):
    prog=Q[name]
    res={}
    for v in ('spec','lazy_ns'):
        o=dict(base); o.update(V[v])
        for k,x in o.items(): setattr(Opts,k,x)
        d=Driver(prog).explore(); res[v]=d
    g,o,pj,n=brute(prog)
    d=res['spec']; l=res['lazy_ns']
    okc = set(d.graphs['complete'])==g['complete'] and set(d.graphs['deadlock'])==g['deadlock']
    okl = set(l.graphs['complete'])==g['complete'] and set(l.graphs['deadlock'])==g['deadlock']
    dup=sum(1 for st in d.graphs for c,k in d.graphs[st].items() if k>1)
    print('%-10s | graphs: complete %d, deadlock %d | pthread-level: complete %d, deadlock %d | eager(3.3): blocked %d pruned %d total %d %s dup=%d | lazy: blocked %d pruned %d total %d %s'%(
        name,len(g['complete']),len(g['deadlock']),len(pj['complete']),len(pj['deadlock']),
        d.stats['blocked'],d.stats['pruned'],sum(d.stats[k] for k in('complete','deadlock','blocked','pruned')),'OK' if okc else 'MISMATCH',dup,
        l.stats['blocked'],l.stats['pruned'],sum(l.stats[k] for k in('complete','deadlock','blocked','pruned')),'OK' if okl else 'MISMATCH'))
    oc=defaultdict(int)
    # outcome -> number of graphs: recompute by brute force canon
    for k in sorted(o,key=str): print('      outcome %s'%(k,))
if __name__=="__main__":
    for n in sys.argv[1:]: row(n)
