#include <genmc.h>
#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; atomic_store_explicit(&x, 0, memory_order_relaxed); { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 1, memory_order_relaxed, memory_order_acquire); r = e; } return 0; }
void *t0(void *a){ int r = 0; r = atomic_load_explicit(&x, memory_order_relaxed); pthread_mutex_lock(&m); if (p == 1) { atomic_store_explicit(&x, 2, memory_order_seq_cst); } pthread_mutex_unlock(&m); pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&x, 0, memory_order_relaxed); while (atomic_load_explicit(&x, memory_order_relaxed) == 0) ; r = atomic_load_explicit(&x, memory_order_seq_cst); return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); __VERIFIER_assume(r != 0); pthread_join(p_[0],0); pthread_join(p_[1],0); return 0; }
