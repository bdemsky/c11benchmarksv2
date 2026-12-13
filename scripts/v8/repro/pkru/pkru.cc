// T6 repro: PKRU (the x86 protection-key rights register) is per kernel
// thread; C11Tester runs every model thread on one kernel thread
// (swapcontext), switching the TLS base but not PKRU.  One thread's
// pkey_set (wrpkru) then changes the rights of the others.  V8's
// RwxMemoryWriteScope / CFIMetadataWriteScope does exactly this around
// writes to its pkey-protected JSDispatchTable (F3).
// Natively: never faults.  Under C11Tester: SIGSEGV (si_code 4,
// SEGV_PKUERR) when a thread is switched out inside its write window and
// the other thread closes its own window.
#include <sys/mman.h>
#include <atomic>
#include <cstdio>
#include <pthread.h>
static std::atomic<long> *slot;
static int key;
static void *worker(void *) {
  for (int i = 0; i < 4; i++) {
    pkey_set(key, 0);                       // open the write window
    slot->store(i, std::memory_order_relaxed);
    slot->store(i + 1, std::memory_order_relaxed);
    pkey_set(key, PKEY_DISABLE_WRITE);      // close it
  }
  return nullptr;
}
int main() {
  key = pkey_alloc(0, PKEY_DISABLE_WRITE);
  if (key < 0) { perror("pkey_alloc (no PKU?)"); return 2; }
  void *p = mmap(nullptr, 4096, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (pkey_mprotect(p, 4096, PROT_READ | PROT_WRITE, key)) { perror("pkey_mprotect"); return 2; }
  slot = static_cast<std::atomic<long> *>(p);
  pthread_t a, b;
  pthread_create(&a, nullptr, worker, nullptr);
  pthread_create(&b, nullptr, worker, nullptr);
  pthread_join(a, nullptr);
  pthread_join(b, nullptr);
  printf("ok %ld\n", slot->load());
  return 0;
}
