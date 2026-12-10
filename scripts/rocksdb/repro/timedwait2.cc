// Two timed waits: the signaller first waits 50 ms on its own condvar (nobody
// signals it, so it must time out), then sets `done` and signals.  The main
// thread waits with a 30 s deadline.  If both threads are blocked, only the
// 50 ms deadline may expire first, so main must never see ETIMEDOUT.
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <pthread.h>
pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER, mu2 = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t cv = PTHREAD_COND_INITIALIZER, cv2 = PTHREAD_COND_INITIALIZER;
bool done = false;
static timespec in_ms(long ms) {
  timespec t; clock_gettime(CLOCK_REALTIME, &t);
  t.tv_sec += ms / 1000; t.tv_nsec += (ms % 1000) * 1000000;
  if (t.tv_nsec >= 1000000000) { t.tv_sec++; t.tv_nsec -= 1000000000; }
  return t;
}
static void* signaller(void*) {
  timespec d = in_ms(50);
  pthread_mutex_lock(&mu2);
  while (pthread_cond_timedwait(&cv2, &mu2, &d) != ETIMEDOUT) {}
  pthread_mutex_unlock(&mu2);
  pthread_mutex_lock(&mu); done = true; pthread_cond_broadcast(&cv); pthread_mutex_unlock(&mu);
  return nullptr;
}
int main() {
  pthread_t t; pthread_create(&t, nullptr, signaller, nullptr);
  timespec start; clock_gettime(CLOCK_REALTIME, &start);
  timespec dl = in_ms(30000);
  int timeouts = 0;
  pthread_mutex_lock(&mu);
  while (!done) if (pthread_cond_timedwait(&cv, &mu, &dl) == ETIMEDOUT) { timeouts++; break; }
  pthread_mutex_unlock(&mu);
  pthread_join(t, nullptr);
  timespec end; clock_gettime(CLOCK_REALTIME, &end);
  printf("timeouts %d after %ld ms (deadline 30000 ms)\n", timeouts, (end.tv_sec - start.tv_sec) * 1000 + (end.tv_nsec - start.tv_nsec) / 1000000);
  if (timeouts) abort();
}
