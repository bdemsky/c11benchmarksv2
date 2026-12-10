#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
void __VERIFIER_assume(int);
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; r = atomic_load_explicit(&x, memory_order_seq_cst); r = atomic_fetch_add_explicit(&x, 1, memory_order_release); return 0; }
void *t0(void *a){ int r = 0; atomic_store_explicit(&x, 1, memory_order_release); pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); atomic_store_explicit(&x, 0, memory_order_release); return 0; }
void *t1(void *a){ int r = 0; if (r == 2) { r = atomic_load_explicit(&x, memory_order_acquire); } r = atomic_load_explicit(&x, memory_order_acquire); if (r == 1) { while (atomic_load_explicit(&x, memory_order_relaxed) == 1) ; } return 0; }
void *t2(void *a){ int r = 0; r = atomic_fetch_add_explicit(&x, 1, memory_order_release); if (r == 1) { r = atomic_load_explicit(&x, memory_order_relaxed); } if (r == 0) { pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); } return 0; }
int main(){ pthread_t p_[3]; int r = 0;
 atomic_init(&x, 1); pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); pthread_create(&p_[2],0,t2,0); r = atomic_fetch_add_explicit(&x, 1, memory_order_relaxed); pthread_join(p_[0],0); pthread_join(p_[1],0); pthread_join(p_[2],0); r = atomic_load_explicit(&x, memory_order_relaxed); return 0; }
