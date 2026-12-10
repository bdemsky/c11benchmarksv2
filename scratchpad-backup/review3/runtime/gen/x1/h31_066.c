#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; atomic_store_explicit(&y, 1, memory_order_relaxed); r = atomic_load_explicit(&y, memory_order_acquire); return 0; }
void *t0(void *a){ int r = 0; r = atomic_load_explicit(&y, memory_order_relaxed); if (r == 1) { r = atomic_load_explicit(&x, memory_order_seq_cst); } if (r == 2) { pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); } return 0; }
void *t1(void *a){ int r = 0; pthread_mutex_lock(&m); if (p == 1) { atomic_store_explicit(&x, 0, memory_order_release); } pthread_mutex_unlock(&m); pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); atomic_store_explicit(&y, 1, memory_order_release); pthread_join(p_[0],0); pthread_join(p_[1],0); atomic_store_explicit(&x, 2, memory_order_release); return 0; }
