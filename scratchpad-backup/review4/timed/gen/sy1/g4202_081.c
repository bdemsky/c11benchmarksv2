#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_acq_rel, memory_order_seq_cst); r = e; } r = atomic_exchange_explicit(&x, 1, memory_order_seq_cst); if (pthread_mutex_trylock(&m)==0) { { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 2, memory_order_acq_rel, memory_order_seq_cst); r = e; } pthread_mutex_unlock(&m); } { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_acq_rel, memory_order_seq_cst); r = e; } return 0; }
void *t1(void *a){ int r = 0; if (r == 0) { r = atomic_fetch_add_explicit(&y, 1, memory_order_acq_rel); } atomic_store_explicit(&x, 2, memory_order_seq_cst); return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_join(p[0],0); pthread_join(p[1],0); r = atomic_exchange_explicit(&y, 0, memory_order_seq_cst); return 0; }
