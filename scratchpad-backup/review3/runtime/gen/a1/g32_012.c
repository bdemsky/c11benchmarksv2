#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; r = atomic_exchange_explicit(&y, 0, memory_order_acquire); { int e = 2; atomic_compare_exchange_strong_explicit(&y, &e, 2, memory_order_acq_rel, memory_order_relaxed); r = e; } return 0; }
void *t1(void *a){ int r = 0; r = atomic_fetch_add_explicit(&y, 1, memory_order_release); r = atomic_exchange_explicit(&y, 1, memory_order_relaxed); return 0; }
void *t2(void *a){ int r = 0; if (r == 2) { atomic_store_explicit(&x, 1, memory_order_release); } { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_relaxed, memory_order_acquire); r = e; } atomic_store_explicit(&x, 1, memory_order_relaxed); return 0; }
int main(){ pthread_t p[3]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); r = atomic_load_explicit(&x, memory_order_acquire); pthread_join(p[0],0); pthread_join(p[1],0); pthread_join(p[2],0); { int e = 2; atomic_compare_exchange_strong_explicit(&y, &e, 1, memory_order_acq_rel, memory_order_relaxed); r = e; } return 0; }
