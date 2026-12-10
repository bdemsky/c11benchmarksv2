#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; r = atomic_load_explicit(&x, memory_order_relaxed); return 0; }
void *t0(void *a){ int r = 0; atomic_store_explicit(&x, 0, memory_order_release); r = atomic_load_explicit(&x, memory_order_seq_cst); __VERIFIER_assume(r != 1); return 0; }
void *t1(void *a){ int r = 0; pthread_mutex_lock(&m); if (p == 1) { r = atomic_load_explicit(&x, memory_order_seq_cst); } pthread_mutex_unlock(&m); atomic_store_explicit(&x, 0, memory_order_seq_cst); if (r == 0) { __VERIFIER_assume(r != 1); } return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); while (atomic_load_explicit(&x, memory_order_seq_cst) == 1) ; pthread_join(p_[0],0); pthread_join(p_[1],0); atomic_store_explicit(&x, 0, memory_order_relaxed); return 0; }
