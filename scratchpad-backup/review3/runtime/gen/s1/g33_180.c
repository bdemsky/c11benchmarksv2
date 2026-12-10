#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; pthread_mutex_lock(&m); atomic_store_explicit(&y, 2, memory_order_seq_cst); pthread_mutex_unlock(&m); if (pthread_mutex_trylock(&m)==0) { r = atomic_exchange_explicit(&y, 0, memory_order_relaxed); pthread_mutex_unlock(&m); } atomic_store_explicit(&y, 2, memory_order_seq_cst); atomic_store_explicit(&x, 1, memory_order_relaxed); return 0; }
void *t1(void *a){ int r = 0; pthread_mutex_lock(&m); r = atomic_load_explicit(&x, memory_order_relaxed); pthread_mutex_unlock(&m); if (pthread_mutex_trylock(&m)==0) { r = atomic_load_explicit(&x, memory_order_seq_cst); pthread_mutex_unlock(&m); } { int e = 0; atomic_compare_exchange_strong_explicit(&x, &e, 1, memory_order_acq_rel, memory_order_seq_cst); r = e; } return 0; }
int main(){ pthread_t p[2]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); if (pthread_mutex_trylock(&m)==0) { r = atomic_exchange_explicit(&x, 1, memory_order_acquire); pthread_mutex_unlock(&m); } pthread_join(p[0],0); pthread_join(p[1],0); return 0; }
