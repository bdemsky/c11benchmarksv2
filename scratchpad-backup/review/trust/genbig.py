import random, sys
def mo(r, kind):
    c = {'l':['relaxed','acquire','seq_cst'], 's':['relaxed','release','seq_cst'], 'x':['relaxed','acquire','release','acq_rel','seq_cst']}[kind]
    if MODE=='sc': return 'memory_order_seq_cst'
    if MODE=='rel': return 'memory_order_'+r.choice(c[:-1])
    return 'memory_order_'+r.choice(c)
def gen(seed):
    r = random.Random(seed)
    nt = r.choice([2,2,3,3,4]) if not NT else NT
    nv = r.choice([1,2,2,3])
    out = ['#include <pthread.h>','#include <stdatomic.h>','atomic_int v[%d];'%nv]
    budget = r.randint(7, 11 if nt<4 else 10)
    per = [1]*nt
    for _ in range(budget-nt): per[r.randrange(nt)] += 1
    for t in range(nt):
        out.append('void *t%d(void *a){ int r=0,e; (void)e;'%t)
        for i in range(per[t]):
            x = 'v[%d]'%r.randrange(nv)
            k = r.choice('lllssscfxn' if FENCE else 'lllssscfx')
            cond = ''
            if r.random()<0.25: cond = 'if (r==%d) '%r.randint(0,2)
            if k=='l': s='r=atomic_load_explicit(&%s,%s);'%(x,mo(r,'l'))
            elif k=='s': s='atomic_store_explicit(&%s,%d,%s);'%(x,r.randint(1,2),mo(r,'s'))
            elif k=='c':
                m=mo(r,'x'); 
                fm={'memory_order_seq_cst':'memory_order_seq_cst','memory_order_acquire':'memory_order_acquire','memory_order_acq_rel':'memory_order_acquire'}.get(m,'memory_order_relaxed')
                s='{e=%d; r=atomic_compare_exchange_strong_explicit(&%s,&e,%d,%s,%s)?5:e;}'%(r.randint(0,2),x,r.randint(1,3),m,fm)
            elif k=='f': s='r=atomic_fetch_add_explicit(&%s,1,%s);'%(x,mo(r,'x'))
            elif k=='x': s='r=atomic_exchange_explicit(&%s,%d,%s);'%(x,r.randint(1,2),mo(r,'x'))
            else: s='atomic_thread_fence(%s);'%mo(r,'x')
            out.append('  '+cond+s)
        out.append('  return 0;}')
    out.append('int main(){ pthread_t t[%d];'%nt)
    for t in range(nt): out.append('  pthread_create(&t[%d],0,t%d,0);'%(t,t))
    if r.random()<0.7:
        for t in range(nt): out.append('  pthread_join(t[%d],0);'%t)
        if r.random()<0.5: out.append('  int q=atomic_load(&v[0]); (void)q;')
    out.append('  return 0;}')
    return '\n'.join(out)+'\n'
MODE=sys.argv[1]; FENCE=int(sys.argv[2]); NT=int(sys.argv[3]); a=int(sys.argv[4]); b=int(sys.argv[5]); d=sys.argv[6]
for s in range(a,b):
    open('%s/%s_%d_%d.c'%(d,MODE,FENCE,s),'w').write(gen(s))
