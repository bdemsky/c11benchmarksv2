// T4 reproducer (ClickHouse ClickHouse's thread-wrapper component shape): the program defines
// pthread_mutex_lock/unlock itself and forwards to glibc's internal
// __pthread_mutex_lock/__pthread_mutex_unlock.  The executable's definitions
// win over libmodel's, so the model never sees the mutex: a std::future wait
// (mutex + condvar) blocks in the kernel and the run hangs.  Program-side
// interposition, same class as brpc's NO_PTHREAD_MUTEX_HOOK.
#include <future>
#include <pthread.h>
#include <cstdio>
extern "C" int real_lock(pthread_mutex_t *);
extern "C" int real_unlock(pthread_mutex_t *);
__asm__(".symver real_lock, __pthread_mutex_lock@GLIBC_2.2.5");
__asm__(".symver real_unlock, __pthread_mutex_unlock@GLIBC_2.2.5");
extern "C" int pthread_mutex_lock(pthread_mutex_t *m) { return real_lock(m); }
extern "C" int pthread_mutex_unlock(pthread_mutex_t *m) { return real_unlock(m); }
int main() {
  std::promise<int> p;
  auto f = p.get_future();
  std::thread t([&] { p.set_value(7); });
  int v = f.get();
  t.join();
  printf("v=%d\n", v);
}
