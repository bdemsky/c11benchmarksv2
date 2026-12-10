import random, sys
def gen(seed):
    r = random.Random(seed)
    nv = 2; nt = r.choice([2,3,3])
    out = ['#include <pthread.h>','#include <stdatomic.h>','#include <assert.h>','atomic_int v[%d];'%nv,'pthread_mutex_t m=PTHREAD_MUTEX_INITIALIZER; int pl;']
    for t in range(nt):
        out.append('void *t%d(void *a){ int r=0,e; (void)e;'%t)
        for i in range(r.randint(1,4)):
            x = 'v[%d]'%r.randrange(nv)
            k = r.choice('lsswwcfmM')
            if k=='l': s='r=atomic_load(&%s);'%x
            elif k=='s': s='atomic_store(&%s,%d);'%(x,r.randint(1,2))
            elif k=='w': s='while (atomic_load(&%s) %s %d) ;'%(x,r.choice(['!=','==','<']),r.randint(0,2))
            elif k=='c': s='{e=%d; while(!atomic_compare_exchange_strong(&%s,&e,%d)) e=%d;}'%((lambda a:(a,x,r.randint(1,2),a))(r.randint(0,1)))
            elif k=='f': s='r=atomic_fetch_add(&%s,1);'%x
            elif k=='m': s='pthread_mutex_lock(&m); pl++; pthread_mutex_unlock(&m);'
            else: s='pthread_mutex_lock(&m); atomic_store(&%s,pl); pthread_mutex_unlock(&m);'%x
            out.append('  '+s)
        out.append('  return 0;}')
    out.append('int main(){ pthread_t t[%d];'%nt)
    for t in range(nt): out.append('  pthread_create(&t[%d],0,t%d,0);'%(t,t))
    for t in range(nt): out.append('  pthread_join(t[%d],0);'%t)
    out.append('  return 0;}')
    return '\n'.join(out)+'\n'
a=int(sys.argv[1]); b=int(sys.argv[2]); d=sys.argv[3]
for s in range(a,b): open('%s/s_%d.c'%(d,s),'w').write(gen(s))
