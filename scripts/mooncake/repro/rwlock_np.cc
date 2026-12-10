// T6: a rwlock statically initialized with glibc's
// PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP (as gnulib/libgnutls do)
// sets __flags = 2 at byte offset 48, the word libmodel uses as lock state.
// Natively this prints "ok". Under C11Tester the single thread spins in
// pthread_rwlock_wrlock forever, memory grows until the OOM kill.
#define _GNU_SOURCE 1
#include <pthread.h>
#include <cstdio>
#include <thread>
static pthread_rwlock_t lk = PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP;
int main() {
  std::thread t([] {});
  pthread_rwlock_wrlock(&lk);
  pthread_rwlock_unlock(&lk);
  t.join();
  printf("ok\n");
}
