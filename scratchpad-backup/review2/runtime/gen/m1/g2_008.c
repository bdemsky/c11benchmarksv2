#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; { int e = 1; atomic_compare_exchange_strong_explicit(&y, &e, 3, memory_order_relaxed, memory_order_seq_cst); r = e; } atomic_store_explicit(&x, 1, memory_order_release); return 0; }
void *t1(void *a){ int r = 0; { int e = 2; atomic_compare_exchange_strong_explicit(&y, &e, 1, memory_order_release, memory_order_acquire); r = e; } r = atomic_fetch_add_explicit(&y, 1, memory_order_relaxed); atomic_store_explicit(&x, 1, memory_order_seq_cst); return 0; }
void *t2(void *a){ int r = 0; if (r == 0) { r = atomic_exchange_explicit(&y, 0, memory_order_release); } atomic_store_explicit(&x, 1, memory_order_relaxed); atomic_store_explicit(&y, 1, memory_order_release); return 0; }
int main(){ pthread_t p[3]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); pthread_join(p[0],0); pthread_join(p[1],0); pthread_join(p[2],0); return 0; }
