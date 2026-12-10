#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
void __VERIFIER_assume(int);
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; { int e = 0; atomic_compare_exchange_strong_explicit(&y, &e, 2, memory_order_acquire, memory_order_seq_cst); r = e; } return 0; }
void *t0(void *a){ int r = 0; while (atomic_load_explicit(&x, memory_order_seq_cst) == 1) ; r = atomic_load_explicit(&y, memory_order_acquire); __VERIFIER_assume(r != 0); return 0; }
void *t1(void *a){ int r = 0; if (r == 0) { atomic_store_explicit(&y, 0, memory_order_seq_cst); } r = atomic_load_explicit(&x, memory_order_acquire); __VERIFIER_assume(r != 1); return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); atomic_store_explicit(&x, 2, memory_order_relaxed); pthread_join(p_[0],0); pthread_join(p_[1],0); atomic_store_explicit(&x, 0, memory_order_relaxed); return 0; }
