#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
void __VERIFIER_assume(int);
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; r = atomic_fetch_add_explicit(&y, 1, memory_order_seq_cst); r = atomic_load_explicit(&y, memory_order_seq_cst); return 0; }
void *t0(void *a){ int r = 0; if (r == 1) { r = atomic_load_explicit(&y, memory_order_acquire); } { pthread_t c; pthread_create(&c,0,child,0); { int e = 0; atomic_compare_exchange_strong_explicit(&y, &e, 2, memory_order_acq_rel, memory_order_seq_cst); r = e; } pthread_join(c,0); } { int e = 1; atomic_compare_exchange_strong_explicit(&y, &e, 1, memory_order_seq_cst, memory_order_seq_cst); r = e; } return 0; }
void *t1(void *a){ int r = 0; pthread_mutex_lock(&m); if (p == 0) { r = atomic_fetch_add_explicit(&y, 1, memory_order_acquire); } pthread_mutex_unlock(&m); r = atomic_load_explicit(&y, memory_order_seq_cst); return 0; }
void *t2(void *a){ int r = 0; pthread_mutex_lock(&m); if (p == 0) { r = atomic_load_explicit(&y, memory_order_acquire); } pthread_mutex_unlock(&m); atomic_store_explicit(&x, 2, memory_order_seq_cst); return 0; }
int main(){ pthread_t p_[3]; int r = 0;
 atomic_init(&x, 1); pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); pthread_create(&p_[2],0,t2,0); pthread_join(p_[0],0); pthread_join(p_[1],0); pthread_join(p_[2],0); r = atomic_load_explicit(&y, memory_order_acquire); return 0; }
