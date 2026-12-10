// A waits for a mutex with a 10 s timed lock; B releases it almost at once and then waits up to 1 s
// (or 100 ms of the program's clock) for A's acknowledgement.
#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <errno.h>
#include <unistd.h>
#include <semaphore.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER; sem_t ack, held;
static struct timespec in_ms(clockid_t clk, long ms) { struct timespec t; clock_gettime(clk, &t);
	t.tv_nsec += (ms%1000) * 1000000; t.tv_sec += ms/1000; while (t.tv_nsec >= 1000000000) { t.tv_sec++; t.tv_nsec -= 1000000000; } return t; }
static long long now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec*1000000000LL+t.tv_nsec; }
void *B(void *a){
#if MODE==0
  pthread_mutex_lock(&m); sem_post(&held); usleep(1000); pthread_mutex_unlock(&m);
#elif MODE==1
  pthread_rwlock_wrlock(&rw); sem_post(&held); usleep(1000); pthread_rwlock_unlock(&rw);
#else
  sem_post(&held); usleep(1000); return 0;
#endif
  struct timespec ts = in_ms(CLOCK_REALTIME, 1000);
  if (sem_timedwait(&ack, &ts)) { fprintf(stderr, "BUG: B released the lock but A's ack did not come within 1 s\n"); abort(); }
  return 0; }
int main(){ pthread_t t; sem_init(&ack,0,0); sem_init(&held,0,0); pthread_create(&t,0,B,0); sem_wait(&held);
  long long t0 = now(); struct timespec ts = in_ms(CLOCK_REALTIME, 10000); int r;
#if MODE==0
  r = pthread_mutex_timedlock(&m, &ts);
#elif MODE==1
  r = pthread_rwlock_timedrdlock(&rw, &ts);
#else
  r = pthread_timedjoin_np(t, 0, &ts);
#endif
  long long el = now() - t0;
  if (r) { fprintf(stderr, "BUG: rc=%d\n", r); abort(); }
  if (el > 500000000LL) { fprintf(stderr, "BUG: the lock/join was available after 1 ms but the timed call returned after %lld ms\n", el/1000000); abort(); }
  sem_post(&ack);
  if (MODE != 2) pthread_join(t,0); return 0; }
