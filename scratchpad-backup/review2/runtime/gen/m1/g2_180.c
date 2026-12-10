#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; r = atomic_fetch_add_explicit(&x, 1, memory_order_release); atomic_store_explicit(&x, 2, memory_order_release); pthread_mutex_lock(&m); r = atomic_exchange_explicit(&x, 0, memory_order_release); pthread_mutex_unlock(&m); atomic_store_explicit(&x, 2, memory_order_release); return 0; }
void *t1(void *a){ int r = 0; r = atomic_fetch_add_explicit(&x, 1, memory_order_seq_cst); atomic_store_explicit(&x, 2, memory_order_seq_cst); pthread_mutex_lock(&m); { int e = 1; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_seq_cst, memory_order_seq_cst); r = e; } pthread_mutex_unlock(&m); pthread_mutex_lock(&m); { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 2, memory_order_seq_cst, memory_order_acquire); r = e; } pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); r = atomic_fetch_add_explicit(&x, 1, memory_order_acq_rel); pthread_join(p[0],0); pthread_join(p[1],0); return 0; }
