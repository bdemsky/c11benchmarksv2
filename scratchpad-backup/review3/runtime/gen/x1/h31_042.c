#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; atomic_store_explicit(&x, 2, memory_order_release); { int e = 2; atomic_compare_exchange_strong_explicit(&y, &e, 2, memory_order_acquire, memory_order_relaxed); r = e; } return 0; }
void *t0(void *a){ int r = 0; r = atomic_load_explicit(&x, memory_order_acquire); atomic_store_explicit(&y, 1, memory_order_release); while (atomic_load_explicit(&y, memory_order_relaxed) == 0) ; return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&y, 0, memory_order_release); atomic_store_explicit(&y, 2, memory_order_release); r = atomic_load_explicit(&x, memory_order_seq_cst); return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); pthread_join(p_[0],0); pthread_join(p_[1],0); return 0; }
