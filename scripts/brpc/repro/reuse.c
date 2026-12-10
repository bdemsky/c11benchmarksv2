/* T1 reads a heap block and frees it; T2 later mallocs the same size and
 * writes it.  The only ordering between them is glibc's allocator (relaxed
 * flag otherwise), so any report on the reused block is a false positive
 * caused by malloc/free not being modelled. */
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
static atomic_int flag;
static void *volatile p1, *volatile p2;
static void *t1(void *a) {
  int *p = malloc(40); p[0] = 1; p1 = p;  /* fresh block */
  int r = ((volatile int *)p)[0]; (void)r;
  free(p);
  atomic_store_explicit(&flag, 1, memory_order_relaxed);
  return 0;
}
static void *t2(void *a) {
  while (!atomic_load_explicit(&flag, memory_order_relaxed)) ;
  int *q = malloc(40); p2 = q;
  q[0] = 2;
  return 0;
}
int main() {
  pthread_t a, b;
  pthread_create(&a, 0, t1, 0); pthread_create(&b, 0, t2, 0);
  pthread_join(a, 0); pthread_join(b, 0);
  printf("same block: %d\n", p1 == p2);
  return 0;
}
