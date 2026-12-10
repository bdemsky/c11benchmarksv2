// A waiter uses pthread_cond_timedwait with a deadline 30 s in the future;
// another thread sets a flag and signals.  The whole program takes
// milliseconds, so ETIMEDOUT must never be returned.
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <pthread.h>
pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t cv = PTHREAD_COND_INITIALIZER;
bool done = false;
static void* signaller(void*) {
  pthread_mutex_lock(&mu); done = true; pthread_cond_broadcast(&cv); pthread_mutex_unlock(&mu);
  return nullptr;
}
int main() {
  pthread_t t; pthread_create(&t, nullptr, signaller, nullptr);
  timespec start, dl; clock_gettime(CLOCK_REALTIME, &start); dl = start; dl.tv_sec += 30;
  int timeouts = 0;
  pthread_mutex_lock(&mu);
  while (!done) if (pthread_cond_timedwait(&cv, &mu, &dl) == ETIMEDOUT) { timeouts++; break; }
  pthread_mutex_unlock(&mu);
  pthread_join(t, nullptr);
  timespec end; clock_gettime(CLOCK_REALTIME, &end);
  printf("timeouts %d after %ld ms (deadline 30000 ms)\n", timeouts, (end.tv_sec - start.tv_sec) * 1000 + (end.tv_nsec - start.tv_nsec) / 1000000);
  if (timeouts) abort();
}
