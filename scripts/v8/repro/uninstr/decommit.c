/* atomic store to an anonymous page, decommit it (madvise DONTNEED, as V8's
 * page allocator does), then atomic load: the kernel zeroed the page. */
#include <stdatomic.h>
#include <stdio.h>
#include <pthread.h>
#include <sys/mman.h>
static void *t(void *a) { return a; }
int main(void) {
  pthread_t th; pthread_create(&th, 0, t, 0);
  _Atomic long *p = mmap(0, 4096, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  atomic_store_explicit(p, 5, memory_order_relaxed);
  madvise((void *)p, 4096, MADV_DONTNEED);
  long a = atomic_load_explicit(p, memory_order_relaxed);
  atomic_store_explicit(p, 6, memory_order_relaxed);
  mmap((void *)p, 4096, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED, -1, 0);
  long b = atomic_load_explicit(p, memory_order_relaxed);
  printf("after madvise: %ld, after mmap MAP_FIXED: %ld (memory holds 0, 0)\n", a, b);
  pthread_join(th, 0);
  return 0;
}
