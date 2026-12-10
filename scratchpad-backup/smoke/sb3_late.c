#include <stdio.h>
#include <stdatomic.h>
#include <pthread.h>
atomic_int x, y; int r1, r2;
static void *t1(void *a) { atomic_store_explicit(&x, 1, memory_order_relaxed); r1 = atomic_load_explicit(&y, memory_order_relaxed); return 0; }
static void *t2(void *a) { atomic_store_explicit(&y, 1, memory_order_relaxed); r2 = atomic_load_explicit(&x, memory_order_relaxed); return 0; }
int main() { pthread_t a, b; atomic_thread_fence(memory_order_seq_cst); atomic_init(&x, 0); atomic_init(&y, 0);
  pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0); pthread_join(a,0); pthread_join(b,0);
  printf("r1=%d r2=%d\n", r1, r2); return 0; }
