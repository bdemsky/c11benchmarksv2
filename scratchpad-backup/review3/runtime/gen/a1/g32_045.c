#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; if (r == 1) { { int e = 1; atomic_compare_exchange_strong_explicit(&x, &e, 1, memory_order_acquire, memory_order_seq_cst); r = e; } } atomic_store_explicit(&y, 1, memory_order_relaxed); r = atomic_load_explicit(&x, memory_order_seq_cst); return 0; }
void *t1(void *a){ int r = 0; { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_seq_cst, memory_order_relaxed); r = e; } { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 1, memory_order_relaxed, memory_order_seq_cst); r = e; } return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); r = atomic_fetch_add_explicit(&x, 1, memory_order_release); pthread_join(p[0],0); pthread_join(p[1],0); return 0; }
