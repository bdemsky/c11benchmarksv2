// Reduced from DuckStation Threading::Mutex (THREADING_DEBUG_CHECKS) + common-tests ThreadingMutex.MutualExclusion
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <pthread.h>
#include <unistd.h>
#include <thread>
static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
static std::atomic<uintptr_t> owner{0};
static int value;
static void lock() {
  uintptr_t me = gettid();
  if (owner.load(std::memory_order_relaxed) == me) { printf("assert: owner==me (%lu)\n", (unsigned long)me); abort(); }
  pthread_mutex_lock(&m);
  owner.store(me, std::memory_order_relaxed);
}
static void unlock() {
  owner.store(0, std::memory_order_relaxed);
  pthread_mutex_unlock(&m);
}
int main() {
  std::thread t[2];
  for (auto& x : t) x = std::thread([] { printf("tid %d\n", (int)gettid()); for (int j = 0; j < 3; j++) { lock(); value++; unlock(); } });
  for (auto& x : t) x.join();
  printf("value %d\n", value);
}
