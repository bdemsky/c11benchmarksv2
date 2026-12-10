// An anonymous mapping is written with atomics, unmapped, and mapped again
// (the kernel usually returns the same address).  A fresh anonymous mapping
// is zero-filled, so the relaxed load must return 0.
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <sys/mman.h>
#include <thread>
#include <unistd.h>
static void* map() { return mmap(nullptr, 1 << 20, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0); }
int main() {
  std::thread t([] {});  // start the model
  t.join();
  void* p = map();
  auto* a = static_cast<std::atomic<long>*>(p);
  a->store(12345, std::memory_order_relaxed);
  munmap(p, 1 << 20);
  void* q = map();
  auto* b = static_cast<std::atomic<long>*>(q);
  long v = b->load(std::memory_order_relaxed);
  // read the real memory through the kernel (not instrumented)
  int fds[2]; long raw = -1;
  if (pipe(fds) == 0 && write(fds[1], q, sizeof raw) == sizeof raw) read(fds[0], &raw, sizeof raw);
  printf("same address %d, loaded %ld (expect 0), real memory %ld\n", p == q, v, raw);
  if (v != 0) abort();
}
