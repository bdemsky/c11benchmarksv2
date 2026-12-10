#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; r = atomic_fetch_add_explicit(&x, 1, memory_order_acq_rel); atomic_store_explicit(&x, 1, memory_order_relaxed); r = atomic_fetch_add_explicit(&x, 1, memory_order_relaxed); return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&x, 1, memory_order_release); r = atomic_load_explicit(&x, memory_order_relaxed); r = atomic_load_explicit(&x, memory_order_relaxed); return 0; }
void *t2(void *a){ int r = 0; if (r == 2) { r = atomic_exchange_explicit(&x, 1, memory_order_acquire); } atomic_store_explicit(&x, 2, memory_order_relaxed); return 0; }
int main(){ pthread_t p[3]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); r = atomic_load_explicit(&x, memory_order_relaxed); pthread_join(p[0],0); pthread_join(p[1],0); pthread_join(p[2],0); r = atomic_fetch_add_explicit(&x, 1, memory_order_acq_rel); return 0; }
