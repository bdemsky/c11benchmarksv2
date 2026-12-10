import random, sys, os
seed=int(sys.argv[1]); n=int(sys.argv[2]); out=sys.argv[3]
random.seed(seed)
ORD=['memory_order_relaxed','memory_order_acquire','memory_order_release','memory_order_acq_rel','memory_order_seq_cst']
def lo(): return random.choice(['memory_order_relaxed','memory_order_acquire','memory_order_seq_cst'])
def so(): return random.choice(['memory_order_relaxed','memory_order_release','memory_order_seq_cst'])
def ao(): return random.choice(ORD)
def aop(vars):
    v=random.choice(vars); k=random.random()
    if k<0.4: return 'r = atomic_load_explicit(&%s, %s);'%(v,lo())
    if k<0.75: return 'atomic_store_explicit(&%s, %d, %s);'%(v,random.randint(0,2),so())
    if k<0.88: return 'r = atomic_fetch_add_explicit(&%s, 1, %s);'%(v,ao())
    e=random.randint(0,2)
    return '{ int e = %d; atomic_compare_exchange_strong_explicit(&%s, &e, %d, %s, %s); r = e; }'%(e,v,random.randint(1,3),ao(),lo())
def op(vars, depth=0):
    k=random.random()
    if k<0.14: return 'pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m);'
    if k<0.22: return 'pthread_mutex_lock(&m); if (p == %d) { %s } pthread_mutex_unlock(&m);'%(random.randint(0,1), aop(vars))
    if k<0.30: return 'while (atomic_load_explicit(&%s, %s) == %d) ;'%(random.choice(vars),lo(),random.randint(0,1))
    if k<0.36: return '__VERIFIER_assume(r != %d);'%random.randint(0,1)
    if k<0.44 and depth==0: return 'if (r == %d) { %s }'%(random.randint(0,2), op(vars,1))
    if k<0.50 and depth==0: return '{ pthread_t c; pthread_create(&c,0,child,0); %s pthread_join(c,0); }'%aop(vars)
    if k<0.55 and depth==0: return '{ atomic_int *q = malloc(sizeof(atomic_int)); atomic_init(q, 1); r = atomic_fetch_add_explicit(q, r, %s); atomic_store_explicit(&%s, atomic_load(q), %s); free(q); }'%(ao(), random.choice(vars), so())
    return aop(vars)
for i in range(n):
    nt=random.choice([2,2,3]); vars=['x','y'][:random.choice([1,2,2])]
    src='#include <pthread.h>\n#include <stdlib.h>\n#include <stdatomic.h>\nvoid __VERIFIER_assume(int);\natomic_int x, y; int p;\npthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;\n'
    src+='void *child(void *a){ int r = 0; %s return 0; }\n'%(' '.join(aop(vars) for _ in range(random.randint(1,2))))
    for t in range(nt):
        nops=random.randint(1,3)
        src+='void *t%d(void *a){ int r = 0; %s return 0; }\n'%(t,' '.join(op(vars) for _ in range(nops)))
    src+='int main(){ pthread_t p_[%d]; int r = 0;\n'%(nt)
    if random.random()<0.3: src+=' atomic_init(&x, 1);'
    for t in range(nt): src+=' pthread_create(&p_[%d],0,t%d,0);'%(t,t)
    if random.random()<0.5: src+=' '+op(vars,1)
    for t in range(nt): src+=' pthread_join(p_[%d],0);'%t
    if random.random()<0.5: src+=' '+aop(vars)
    src+=' return 0; }\n'
    open(os.path.join(out,'h%d_%03d.c'%(seed,i)),'w').write(src)
