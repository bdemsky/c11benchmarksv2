#include <stdio.h>
#include <stdatomic.h>
#include <pthread.h>
atomic_int data, flag; int f, d;
static void *w(void *a) { atomic_store_explicit(&data, 1, memory_order_relaxed); atomic_store_explicit(&flag, 1, ORD_W); return 0; }
static void *r(void *a) { f = atomic_load_explicit(&flag, ORD_R); d = atomic_load_explicit(&data, memory_order_relaxed); return 0; }
int main() { pthread_t a, b; atomic_init(&data, 0); atomic_init(&flag, 0);
  pthread_create(&a,0,w,0); pthread_create(&b,0,r,0); pthread_join(a,0); pthread_join(b,0);
  printf("f=%d d=%d\n", f, d); return 0; }
