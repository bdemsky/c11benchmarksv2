#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; if (r == 1) { r = atomic_load_explicit(&y, memory_order_relaxed); } { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 2, memory_order_release, memory_order_relaxed); r = e; } if (r == 0) { atomic_store_explicit(&y, 1, memory_order_relaxed); } atomic_store_explicit(&y, 1, memory_order_relaxed); return 0; }
void *t1(void *a){ int r = 0; r = atomic_fetch_add_explicit(&y, 1, memory_order_acquire); r = atomic_load_explicit(&y, memory_order_relaxed); if (r == 0) { atomic_store_explicit(&y, 1, memory_order_release); } r = atomic_load_explicit(&y, memory_order_acquire); return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); r = atomic_load_explicit(&x, memory_order_acquire); pthread_join(p[0],0); pthread_join(p[1],0); r = atomic_load_explicit(&y, memory_order_seq_cst); return 0; }
