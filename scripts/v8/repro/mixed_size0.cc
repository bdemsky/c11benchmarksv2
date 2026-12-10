// Variant of mixed_size.cc: the 16-bit atomic is at offset 0 of the 8-byte plain store.
// plain stores (here one 8-byte store), then a relaxed 16-bit std::atomic_ref load of part of it.
#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <new>
#include <thread>
struct alignas(8) Header { uint32_t gcinfo; uint16_t high; uint16_t low; };
alignas(8) static unsigned char buf[64];
__attribute__((noinline)) static void construct(void *p, uint64_t v) { *static_cast<volatile uint64_t *>(p) = v; }
int main(int argc, char **) {
  std::thread t([] {});            // start the model
  t.join();
  int variant = argc;              // 1: 8-byte plain store; 2: field-wise plain stores
  Header *h = reinterpret_cast<Header *>(buf);
  if (variant == 1) construct(h, 0x0001000200000003ull);
  else { h->gcinfo = 3; h->high = 2; h->low = 1; }
  std::atomic_ref<uint16_t> r(*reinterpret_cast<uint16_t *>(&h->gcinfo));
  uint16_t v = r.load(std::memory_order_relaxed);
  r.store(v | 0x8000, std::memory_order_release);
  printf("first=%x\n", (unsigned)*reinterpret_cast<uint16_t *>(&h->gcinfo));
}
