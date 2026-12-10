/* Repro: a pending alarm() armed before the first pthread_create (a common test
 * watchdog) is not per-execution: it keeps running across C11Tester's executions and
 * kills the whole run with SIGALRM once the *total* time exceeds it. */
#include <pthread.h>
#include <stdatomic.h>
#include <time.h>
#include <unistd.h>
atomic_int x;
static void *f(void *a) { atomic_fetch_add(&x, 1); return 0; }
int main(void) {
  alarm(1);                         /* watchdog: each run takes ~10 ms natively */
  pthread_t t; pthread_create(&t, 0, f, 0);
  struct timespec a, b; clock_gettime(CLOCK_MONOTONIC, &a);
  do clock_gettime(CLOCK_MONOTONIC, &b); while ((b.tv_sec - a.tv_sec) * 1000000000L + (b.tv_nsec - a.tv_nsec) < 10000000L);
  pthread_join(t, 0);
  return 0;
}
