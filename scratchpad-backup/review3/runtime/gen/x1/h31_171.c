#include <pthread.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int x, y; int p;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *child(void *a){ int r = 0; { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_relaxed, memory_order_seq_cst); r = e; } { int e = 1; atomic_compare_exchange_strong_explicit(&x, &e, 2, memory_order_relaxed, memory_order_relaxed); r = e; } return 0; }
void *t0(void *a){ int r = 0; atomic_store_explicit(&x, 1, memory_order_release); { atomic_int *q = malloc(sizeof(atomic_int)); atomic_init(q, 1); r = atomic_fetch_add_explicit(q, r, memory_order_release); atomic_store_explicit(&x, atomic_load(q), memory_order_release); free(q); } while (atomic_load_explicit(&x, memory_order_relaxed) == 1) ; return 0; }
void *t1(void *a){ int r = 0; { pthread_t c; pthread_create(&c,0,child,0); atomic_store_explicit(&x, 1, memory_order_relaxed); pthread_join(c,0); } atomic_store_explicit(&x, 2, memory_order_relaxed); if (r == 1) { { int e = 2; atomic_compare_exchange_strong_explicit(&x, &e, 3, memory_order_relaxed, memory_order_relaxed); r = e; } } return 0; }
int main(){ pthread_t p_[2]; int r = 0;
 pthread_create(&p_[0],0,t0,0); pthread_create(&p_[1],0,t1,0); pthread_join(p_[0],0); pthread_join(p_[1],0); atomic_store_explicit(&x, 1, memory_order_relaxed); return 0; }
