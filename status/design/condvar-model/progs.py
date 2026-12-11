from sim import *
M=('m',0); C=('c',0); C2=('c',1)

def waiter(i, pred=False):
    def f(sh):
        yield ('lock',M)
        if pred:
            while not sh.get('flag'):
                yield ('wait',C,M)
        else:
            yield ('wait',C,M)
        sh['woke%d'%i]=1
        yield ('unlock',M)
    return f
def signaller(locked=True, n=1, kind='signal', setflag=False):
    def f(sh):
        for _ in range(n):
            if locked: yield ('lock',M)
            if setflag: sh['flag']=1
            yield (kind,C)
            if locked: yield ('unlock',M)
    return f

# m2: two lock/unlock threads (mutex parity check: 2 complete, 2 blocked, 1 pruned)
def lu(sh):
    yield ('lock',M); yield ('unlock',M)
if __name__=='__main__':
    import sys
    which=sys.argv[1:] 
    def run(name, prog, **kw):
        if which and name not in which: return
        check(name, prog, **kw)
    run('m2',[lu,lu])
    run('m3',[lu,lu,lu])
    run('a',[waiter(1),waiter(2),signaller()])
    run('b',[waiter(1),waiter(2),signaller(kind='broadcast')])
    # (a') cv3.c of the first review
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
    run('cv3',[cv3_w1,cv3_w2,cv3_n])
    # (c) one waiter, two signals (not under the mutex) racing with its arrival
    run('c',[waiter(1),signaller(locked=False,n=2)])
    run('c_locked',[waiter(1),signaller(locked=True,n=2)])
    run('c_2thr',[waiter(1),signaller(locked=False),signaller(locked=False)])
    # (d) producer/consumer, while-loop predicate, one item
    def consumer(sh):
        yield ('lock',M)
        while sh.get('items',0)==0:
            yield ('wait',C,M)
        sh['items']-=1; sh['got']=sh.get('got',0)+1
        yield ('unlock',M)
    def producer(sh):
        yield ('lock',M); sh['items']=sh.get('items',0)+1; yield ('signal',C); yield ('unlock',M)
    run('d11',[consumer,producer])
    run('d21',[consumer,consumer,producer])
    run('d22',[consumer,consumer,producer,producer])
    # (e) lost wakeup: predicate tested with if, and outside the wait's critical section
    def e_waiter(sh):
        yield ('lock',M); ready=sh.get('ready'); yield ('unlock',M)
        if not ready:
            yield ('lock',M); yield ('wait',C,M); yield ('unlock',M)
        sh['done']=1
    def e_setter(sh):
        yield ('lock',M); sh['ready']=1; yield ('unlock',M); yield ('signal',C)
    run('e',[e_waiter,e_setter])
    # (e2) if-not-while with two consumers and two producers: a consumer can find the queue empty
    def e2_consumer(sh):
        yield ('lock',M)
        if sh.get('items',0)==0:
            yield ('wait',C,M)
        if sh.get('items',0)==0: yield ('bug','empty after wait')
        else: sh['items']-=1
        yield ('unlock',M)
    run('e2',[e2_consumer,e2_consumer,producer,producer])
    # timed waiter against a signal
    def twaiter(sh):
        yield ('lock',M); r=yield ('timedwait',C,M); sh['r']=r; yield ('unlock',M)
    run('t1',[twaiter,signaller()])
    run('t1u',[twaiter,signaller(locked=False)])
    run('t2',[twaiter,waiter(2),signaller()])
    # two condition variables, one mutex
    def w_on(c,i):
        def f(sh):
            yield ('lock',M); yield ('wait',c,M); sh['woke%d'%i]=1; yield ('unlock',M)
        return f
    def s_on(c):
        def f(sh):
            yield ('lock',M); yield ('signal',c); yield ('unlock',M)
        return f
    run('twocv',[w_on(C,1),w_on(C2,2),s_on(C),s_on(C2)])
    # three waiters, two signals (FUTEX_WAKE(2) shape: both signals in one critical section)
    def wake2(sh):
        yield ('lock',M); yield ('signal',C); yield ('signal',C); yield ('unlock',M)
    run('w3s2',[waiter(1),waiter(2),waiter(3),wake2])
