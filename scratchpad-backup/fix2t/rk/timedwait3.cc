// One thread does a 20 ms pthread_cond_timedwait that nobody signals (a
// back-off), while another thread is alive.  POSIX: ETIMEDOUT only once the
// deadline has passed, so the measured wall time must be >= 20 ms.
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <pthread.h>
pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t cv = PTHREAD_COND_INITIALIZER;
static void* idle(void*) { return nullptr; }
static long ms_since(const timespec& a) {
  timespec b; clock_gettime(CLOCK_REALTIME, &b);
  return (b.tv_sec - a.tv_sec) * 1000 + (b.tv_nsec - a.tv_nsec) / 1000000;
}
int main() {
  pthread_t t; pthread_create(&t, nullptr, idle, nullptr);
  timespec start, dl; clock_gettime(CLOCK_REALTIME, &start); dl = start;
  dl.tv_nsec += 20000000; if (dl.tv_nsec >= 1000000000) { dl.tv_sec++; dl.tv_nsec -= 1000000000; }
  pthread_mutex_lock(&mu);
  int rc; while ((rc = pthread_cond_timedwait(&cv, &mu, &dl)) == 0) {}
  pthread_mutex_unlock(&mu);
  long el = ms_since(start);
  pthread_join(t, nullptr);
  printf("rc %d elapsed %s20ms\n", rc, el >= 20 ? ">=" : "<");
  if (el < 20) abort();
}
