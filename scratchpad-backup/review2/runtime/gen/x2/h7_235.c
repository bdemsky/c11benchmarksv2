#include <genmc.h>
#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; { int e = 0; atomic_compare_exchange_strong_explicit(&y, &e, 1, memory_order_acq_rel, memory_order_relaxed); r = e; } atomic_store_explicit(&y, 2, memory_order_relaxed); return 0; }
void *t0(void *a){ int r = 0; r = atomic_load_explicit(&x, memory_order_acquire); { atomic_int *q = malloc(sizeof(atomic_int)); atomic_init(q, 1); r = atomic_fetch_add_explicit(q, r, memory_order_relaxed); atomic_store_explicit(&x, atomic_load(q), memory_order_relaxed); free(q); } __VERIFIER_assume(r != 0); return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&x, 2, memory_order_relaxed); while (atomic_load_explicit(&y, memory_order_acquire) == 0) ; pthread_mutex_lock(&m); if (p == 1) { r = atomic_load_explicit(&x, memory_order_seq_cst); } pthread_mutex_unlock(&m); return 0; }
void *t2(void *a){ int r = 0; { pthread_t c; pthread_create(&c,0,child,0); atomic_store_explicit(&x, 1, memory_order_relaxed); pthread_join(c,0); } { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 1, memory_order_acquire, memory_order_relaxed); r = e; } r = atomic_fetch_add_explicit(&x, 1, memory_order_seq_cst); return 0; }
int main(){ pthread_t p_[3]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); pthread_create(&p_[2],0,t2,0); pthread_join(p_[0],0); pthread_join(p_[1],0); pthread_join(p_[2],0); r = atomic_load_explicit(&x, memory_order_relaxed); return 0; }
