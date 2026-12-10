#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; pthread_mutex_lock(&m); r = atomic_fetch_add_explicit(&y, 1, memory_order_acq_rel); pthread_mutex_unlock(&m); { int e = 1; atomic_compare_exchange_strong_explicit(&y, &e, 2, memory_order_relaxed, memory_order_seq_cst); r = e; } return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&x, 1, memory_order_seq_cst); r = atomic_fetch_add_explicit(&y, 1, memory_order_seq_cst); pthread_mutex_lock(&m); atomic_store_explicit(&x, 2, memory_order_relaxed); pthread_mutex_unlock(&m); if (r == 0) { atomic_store_explicit(&y, 2, memory_order_relaxed); } return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); atomic_store_explicit(&x, 2, memory_order_release); pthread_join(p[0],0); pthread_join(p[1],0); return 0; }
