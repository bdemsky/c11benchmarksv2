import random, sys, os
seed=int(sys.argv[1]); n=int(sys.argv[2]); out=sys.argv[3]; mode=sys.argv[4] if len(sys.argv)>4 else 'atomic'
random.seed(seed)
ORD=['memory_order_relaxed','memory_order_acq_rel','memory_order_seq_cst','memory_order_seq_cst','memory_order_seq_cst']
def lo(): return random.choice(['memory_order_relaxed','memory_order_acquire','memory_order_seq_cst','memory_order_seq_cst','memory_order_seq_cst'])
def so(): return random.choice(['memory_order_relaxed','memory_order_release','memory_order_seq_cst','memory_order_seq_cst','memory_order_seq_cst'])
def ao(): return random.choice(ORD)
def op(vars, depth=0):
    v=random.choice(vars); k=random.random()
    if mode=='sync' and k<0.3 and depth==0:
        r=random.random()
        if r<0.6:
            return 'pthread_mutex_lock(&m); %s pthread_mutex_unlock(&m);'%op(vars,1)
        if r<2:
            return 'if (pthread_mutex_trylock(&m)==0) { %s pthread_mutex_unlock(&m); }'%op(vars,1)
        if r<0.65:
            return 'pthread_rwlock_rdlock(&rw); %s pthread_rwlock_unlock(&rw);'%op(vars,1)
        if r<0.8:
            return 'pthread_rwlock_wrlock(&rw); %s pthread_rwlock_unlock(&rw);'%op(vars,1)
        if r<0.9:
            return 'sem_post(&s);'
        return 'sem_wait(&s);'
    if k<0.35: return 'r = atomic_load_explicit(&%s, %s);'%(v,lo())
    if k<0.65: return 'atomic_store_explicit(&%s, %d, %s);'%(v,random.randint(1,2),so())
    if k<0.78: return 'r = atomic_fetch_add_explicit(&%s, 1, %s);'%(v,ao())
    if k<0.88: return 'r = atomic_exchange_explicit(&%s, %d, %s);'%(v,random.randint(0,2),ao())
    if k<0.94: return 'if (r == %d) { %s }'%(random.randint(0,2), op(vars,1)) if depth==0 else 'r = atomic_load_explicit(&%s, %s);'%(v,lo())
    e=random.randint(0,2)
    return '{ int e = %d; atomic_compare_exchange_strong_explicit(&%s, &e, %d, %s, %s); r = e; }'%(e,v,random.randint(1,3),ao(),lo())
for i in range(n):
    nt=random.choice([2,2,3]); vars=['x','y'][:random.choice([1,2,2])]
    src='#include <pthread.h>\n#include <stdatomic.h>\natomic_int x, y;\npthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;\n'
    for t in range(nt):
        nops=random.randint(1,3 if nt==3 else 4)
        src+='void *t%d(void *a){ int r = 0; %s return 0; }\n'%(t,' '.join(op(vars) for _ in range(nops)))
    src+='int main(){ pthread_t p[%d]; int r = 0;\n'%(nt)
    for t in range(nt): src+=' pthread_create(&p[%d],0,t%d,0);'%(t,t)
    if random.random()<0.5: src+=' '+op(vars)
    for t in range(nt): src+=' pthread_join(p[%d],0);'%t
    if random.random()<0.5: src+=' '+op(vars)
    src+=' return 0; }\n'
    open(os.path.join(out,'g%d_%03d.c'%(seed,i)),'w').write(src)
