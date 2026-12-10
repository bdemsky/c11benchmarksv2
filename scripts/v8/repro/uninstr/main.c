/* instrumented: atomic store 1, uninstrumented plain store 2, then relaxed atomic load (same thread) */
#include <stdatomic.h>
#include <stdio.h>
#include <pthread.h>
void native_store(int *p, int v);
static _Atomic int x;
static void *t(void *a) { return a; }
int main(void) {
  pthread_t th; pthread_create(&th, 0, t, 0);   /* start the model */
  atomic_store_explicit(&x, 1, memory_order_relaxed);
  native_store((int *)&x, 2);
  int v = atomic_load_explicit(&x, memory_order_relaxed);
  printf("loaded %d (memory holds 2)\n", v);
  pthread_join(th, 0);
  return v != 2;
}
