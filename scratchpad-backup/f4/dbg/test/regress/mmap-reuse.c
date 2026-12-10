/* Model state of unmapped or discarded pages: munmap, mremap (moved or
 * shrunk), madvise(MADV_DONTNEED) and mmap(MAP_FIXED) give zero-filled
 * memory, but the model kept the old atomic writes, so a relaxed load of
 * the fresh page could return a stale value (RocksDB clock_cache segfault,
 * T2).  These now forget the range, as free does. */
// EXPECT: -x 20 => Number of buggy executions: 0
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <sys/mman.h>
#define SZ (1 << 20)
static void *map(void) { return mmap(0, SZ, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0); }
static void *t(void *a) { return 0; }
int main() {
  pthread_t th; pthread_create(&th, 0, t, 0); pthread_join(th, 0);
  /* munmap then map again (usually the same address) */
  atomic_long *a = map();
  atomic_store_explicit(a, 12345, memory_order_relaxed);
  munmap(a, SZ);
  atomic_long *b = map();
  assert(atomic_load_explicit(b, memory_order_relaxed) == 0);
  /* madvise(MADV_DONTNEED) zeroes a private anonymous mapping */
  atomic_store_explicit(&b[100], 7, memory_order_relaxed);
  madvise(b, SZ, MADV_DONTNEED);
  assert(atomic_load_explicit(&b[100], memory_order_relaxed) == 0);
  /* MAP_FIXED over it */
  atomic_store_explicit(&b[200], 8, memory_order_relaxed);
  mmap(b, SZ, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED, -1, 0);
  assert(atomic_load_explicit(&b[200], memory_order_relaxed) == 0);
  /* mremap shrink then grow: the dropped tail comes back zero-filled */
  atomic_long *tail = &b[(SZ / 2) / sizeof(long)];
  atomic_store_explicit(tail, 9, memory_order_relaxed);
  atomic_store_explicit(&b[1], 10, memory_order_relaxed);
  atomic_long *c = mremap(b, SZ, SZ / 2, 0);
  assert(c == b);
  c = mremap(c, SZ / 2, SZ, MREMAP_MAYMOVE);
  assert(atomic_load_explicit(&c[(SZ / 2) / sizeof(long)], memory_order_relaxed) == 0);
  assert(atomic_load_explicit(&c[1], memory_order_relaxed) == 10);
  munmap(c, SZ);
  return 0;
}
