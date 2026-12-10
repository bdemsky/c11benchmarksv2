#include <genmc.h>
#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; r = atomic_load_explicit(&x, memory_order_acquire); { int e = 1; atomic_compare_exchange_strong_explicit(&y, &e, 3, memory_order_acquire, memory_order_relaxed); r = e; } return 0; }
void *t0(void *a){ int r = 0; pthread_mutex_lock(&m); p = p + 1; r = p; pthread_mutex_unlock(&m); r = atomic_load_explicit(&x, memory_order_relaxed); return 0; }
void *t1(void *a){ int r = 0; r = atomic_load_explicit(&y, memory_order_acquire); pthread_mutex_lock(&m); if (p == 0) { r = atomic_fetch_add_explicit(&y, 1, memory_order_release); } pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); __VERIFIER_assume(r != 0); pthread_join(p_[0],0); pthread_join(p_[1],0); r = atomic_fetch_add_explicit(&y, 1, memory_order_acquire); return 0; }
