#include <stdio.h>
#include <stdatomic.h>
#include <pthread.h>
#include <stdlib.h>
atomic_int x, y; int r1, r2; int racy;
_Atomic(int*) ptr; int target = 7; atomic_long cnt; _Atomic double dv;
static void *t1(void *a) {
  atomic_store_explicit(&x, 1, memory_order_relaxed);
  r1 = atomic_load_explicit(&y, memory_order_relaxed);
  atomic_store_explicit(&ptr, &target, memory_order_release);
  atomic_fetch_add_explicit(&cnt, 1, memory_order_relaxed);
  atomic_store(&dv, 1.5);
  racy = 1;
  return 0; }
static void *t2(void *a) {
  atomic_store_explicit(&y, 1, memory_order_relaxed);
  r2 = atomic_load_explicit(&x, memory_order_relaxed);
  long e = 0; atomic_compare_exchange_strong(&cnt, &e, 10);
  int *p = atomic_load_explicit(&ptr, memory_order_acquire);
  if (p && *p != 7) abort();
  atomic_thread_fence(memory_order_seq_cst);
  racy = 2;
  return 0; }
int main() {
  pthread_t a, b;
  atomic_init(&x, 0); atomic_init(&y, 0);
  pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0);
  pthread_join(a,0); pthread_join(b,0);
  printf("r1=%d r2=%d cnt=%ld dv=%g\n", r1, r2, atomic_load(&cnt), atomic_load(&dv));
  return 0; }
