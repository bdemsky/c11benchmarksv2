#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
void __VERIFIER_assume(int);
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; { int e = 1; atomic_compare_exchange_strong_explicit(&y, &e, 2, memory_order_acq_rel, memory_order_seq_cst); r = e; } r = atomic_load_explicit(&y, memory_order_relaxed); return 0; }
void *t0(void *a){ int r = 0; atomic_store_explicit(&x, 2, memory_order_relaxed); return 0; }
void *t1(void *a){ int r = 0; r = atomic_fetch_add_explicit(&x, 1, memory_order_acq_rel); if (r == 1) { atomic_store_explicit(&y, 0, memory_order_seq_cst); } r = atomic_load_explicit(&y, memory_order_seq_cst); return 0; }
void *t2(void *a){ int r = 0; if (r == 2) { __VERIFIER_assume(r != 1); } pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); __VERIFIER_assume(r != 0); return 0; }
int main(){ pthread_t p_[3]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); pthread_create(&p_[2],0,t2,0); atomic_store_explicit(&x, 0, memory_order_relaxed); pthread_join(p_[0],0); pthread_join(p_[1],0); pthread_join(p_[2],0); { int e = 1; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_release, memory_order_relaxed); r = e; } return 0; }
