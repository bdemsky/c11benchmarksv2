import random, sys
def mo(r, kind):
    c = {'l':['relaxed','acquire','seq_cst'], 's':['relaxed','release','seq_cst'], 'x':['relaxed','acquire','release','acq_rel','seq_cst']}[kind]
    return 'memory_order_'+r.choice(c)
def op(r,nv):
    x = 'v[%d]'%r.randrange(nv)
    k = r.choice('lllssscfx')
    cond = ''
    if r.random()<0.25: cond = 'if (r==%d) '%r.randint(0,2)
    if k=='l': s='r=atomic_load_explicit(&%s,%s);'%(x,mo(r,'l'))
    elif k=='s': s='atomic_store_explicit(&%s,%d,%s);'%(x,r.randint(1,2),mo(r,'s'))
    elif k=='c':
        m=mo(r,'x')
        fm={'memory_order_seq_cst':'memory_order_seq_cst','memory_order_acquire':'memory_order_acquire','memory_order_acq_rel':'memory_order_acquire'}.get(m,'memory_order_relaxed')
        s='{e=%d; r=atomic_compare_exchange_strong_explicit(&%s,&e,%d,%s,%s)?5:e;}'%(r.randint(0,2),x,r.randint(1,3),m,fm)
    elif k=='f': s='r=atomic_fetch_add_explicit(&%s,1,%s);'%(x,mo(r,'x'))
    else: s='r=atomic_exchange_explicit(&%s,%d,%s);'%(x,r.randint(1,2),mo(r,'x'))
    return '  '+cond+s
def gen(seed):
    r = random.Random(seed)
    nv = r.choice([1,2,2])
    out = ['#include <pthread.h>','#include <stdatomic.h>','atomic_int v[%d];'%nv]
    nt = r.choice([2,3,3]); kids=[]
    fns=[]
    def body(name, n, depth):
        lines=['void *%s(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;'%name]
        for i in range(n):
            if depth<2 and r.random()<0.3 and len(fns)<5:
                cn='c%d'%len(fns); fns.append(cn)
                body(cn, r.randint(1,2), depth+1)
                lines.append('  %spthread_create(&k,0,%s,0);'%('' , cn))
                if r.random()<0.6: lines.append('  pthread_join(k,0);')
            else: lines.append(op(r,nv))
        lines.append('  return 0;}')
        out.extend(lines)
    for t in range(nt): body('t%d'%t, r.randint(1,3), 0)
    out.append('int main(){ pthread_t t[%d];'%nt)
    for t in range(nt): out.append('  pthread_create(&t[%d],0,t%d,0);'%(t,t))
    for t in range(nt): out.append('  pthread_join(t[%d],0);'%t)
    out.append('  return 0;}')
    return '\n'.join(out)+'\n'
a=int(sys.argv[1]); b=int(sys.argv[2]); d=sys.argv[3]
for s in range(a,b): open('%s/n_%d.c'%(d,s),'w').write(gen(s))
