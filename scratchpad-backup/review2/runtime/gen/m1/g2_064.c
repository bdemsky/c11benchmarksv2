#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; atomic_store_explicit(&x, 1, memory_order_seq_cst); { int e = 2; atomic_compare_exchange_strong_explicit(&y, &e, 1, memory_order_release, memory_order_seq_cst); r = e; } { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 1, memory_order_seq_cst, memory_order_relaxed); r = e; } return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&y, 1, memory_order_relaxed); pthread_mutex_lock(&m); atomic_store_explicit(&y, 1, memory_order_release); pthread_mutex_unlock(&m); if (pthread_mutex_trylock(&m)==0) { r = atomic_fetch_add_explicit(&y, 1, memory_order_release); pthread_mutex_unlock(&m); } r = atomic_exchange_explicit(&x, 0, memory_order_release); return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); { int e = 1; atomic_compare_exchange_strong_explicit(&y, &e, 3, memory_order_release, memory_order_seq_cst); r = e; } pthread_join(p[0],0); pthread_join(p[1],0); return 0; }
