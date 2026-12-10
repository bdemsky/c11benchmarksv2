#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
void __VERIFIER_assume(int);
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 1, memory_order_acq_rel, memory_order_acquire); r = e; } return 0; }
void *t0(void *a){ int r = 0; if (r == 1) { pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); } { pthread_t c; pthread_create(&c,0,child,0); r = atomic_load_explicit(&y, memory_order_seq_cst); pthread_join(c,0); } pthread_mutex_lock(&m); if (p == 1) { atomic_store_explicit(&y, 2, memory_order_seq_cst); } pthread_mutex_unlock(&m); return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&y, 1, memory_order_seq_cst); r = atomic_fetch_add_explicit(&y, 1, memory_order_acq_rel); pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); r = atomic_load_explicit(&x, memory_order_relaxed); pthread_join(p_[0],0); pthread_join(p_[1],0); atomic_store_explicit(&x, 0, memory_order_release); return 0; }
