#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t0(void *a){ int r = 0; r = atomic_exchange_explicit(&x, 1, memory_order_acq_rel); atomic_store_explicit(&x, 1, memory_order_release); return 0; }
void *t1(void *a){ int r = 0; if (r == 2) { r = atomic_load_explicit(&x, memory_order_seq_cst); } r = atomic_exchange_explicit(&x, 0, memory_order_seq_cst); if (r == 2) { r = atomic_exchange_explicit(&x, 1, memory_order_seq_cst); } return 0; }
void *t2(void *a){ int r = 0; pthread_mutex_lock(&m); r = atomic_fetch_add_explicit(&x, 1, memory_order_relaxed); pthread_mutex_unlock(&m); if (pthread_mutex_trylock(&m)==0) { r = atomic_load_explicit(&x, memory_order_seq_cst); pthread_mutex_unlock(&m); } if (pthread_mutex_trylock(&m)==0) { r = atomic_load_explicit(&x, memory_order_seq_cst); pthread_mutex_unlock(&m); } return 0; }
int main(){ pthread_t p[3]; int r = 0;
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); if (pthread_mutex_trylock(&m)==0) { r = atomic_exchange_explicit(&x, 2, memory_order_seq_cst); pthread_mutex_unlock(&m); } pthread_join(p[0],0); pthread_join(p[1],0); pthread_join(p[2],0); r = atomic_exchange_explicit(&x, 0, memory_order_acq_rel); return 0; }
