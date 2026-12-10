#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; r = atomic_load_explicit(&x, memory_order_acquire); pthread_mutex_lock(&m); { int e = 2; atomic_compare_exchange_strong_explicit(&y, &e, 2, memory_order_relaxed, memory_order_seq_cst); r = e; } pthread_mutex_unlock(&m); r = atomic_fetch_add_explicit(&y, 1, memory_order_relaxed); atomic_store_explicit(&x, 1, memory_order_seq_cst); return 0; }
void *t1(void *a){ int r = 0; { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_seq_cst, memory_order_seq_cst); r = e; } if (r == 2) { r = atomic_load_explicit(&x, memory_order_seq_cst); } return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); { int e = 0; atomic_compare_exchange_strong_explicit(&y, &e, 3, memory_order_relaxed, memory_order_seq_cst); r = e; } pthread_join(p[0],0); pthread_join(p[1],0); return 0; }
