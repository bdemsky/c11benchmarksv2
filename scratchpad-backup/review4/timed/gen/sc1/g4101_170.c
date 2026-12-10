#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; r = atomic_fetch_add_explicit(&x, 1, memory_order_seq_cst); { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_seq_cst, memory_order_acquire); r = e; } atomic_store_explicit(&x, 1, memory_order_relaxed); return 0; }
void *t1(void *a){ int r = 0; atomic_store_explicit(&x, 1, memory_order_seq_cst); r = atomic_fetch_add_explicit(&x, 1, memory_order_seq_cst); r = atomic_load_explicit(&y, memory_order_acquire); return 0; }
void *t2(void *a){ int r = 0; { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 2, memory_order_seq_cst, memory_order_relaxed); r = e; } atomic_store_explicit(&x, 2, memory_order_release); r = atomic_load_explicit(&y, memory_order_seq_cst); return 0; }
int main(){ pthread_t p[3]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); atomic_store_explicit(&y, 1, memory_order_seq_cst); pthread_join(p[0],0); pthread_join(p[1],0); pthread_join(p[2],0); r = atomic_load_explicit(&y, memory_order_acquire); return 0; }
