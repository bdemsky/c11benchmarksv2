#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <time.h>
#include <errno.h>
#include <unistd.h>
#include <limits.h>
#include <semaphore.h>
#include <stdint.h>
#include <stdatomic.h>
#include <sys/syscall.h>
#include <linux/futex.h>
#define BUG(...) fprintf(stderr, "BUG " __VA_ARGS__)
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
sem_t s; atomic_int fx; atomic_int stage;
static long long now(clockid_t k){ struct timespec t; clock_gettime(k,&t); return t.tv_sec*1000000000LL+t.tv_nsec; }
static struct timespec in_ms(clockid_t clk, long ms) {
	struct timespec t; clock_gettime(clk, &t);
	t.tv_nsec += ms * 1000000; while (t.tv_nsec >= 1000000000) { t.tv_sec++; t.tv_nsec -= 1000000000; }
	return t; }
// holder: holds m and rw(write) for 50ms, then releases; posts sem at 50ms; sets futex at 50 ms; exits at 100ms
void *holder(void *a){ pthread_mutex_lock(&m); pthread_rwlock_wrlock(&rw); atomic_store(&stage,1);
  usleep(50000);
  pthread_mutex_unlock(&m); pthread_rwlock_unlock(&rw); sem_post(&s);
  atomic_store(&fx,1); syscall(SYS_futex,&fx,FUTEX_WAKE,INT_MAX,0,0,0);
  usleep(50000); return 0; }
int main(){ pthread_t t; sem_init(&s,0,0); pthread_create(&t,0,holder,0);
  while(!atomic_load(&stage)) usleep(100);
  long long t0 = now(CLOCK_MONOTONIC); int r; struct timespec ts;
  // short timed attempts: must time out, not before 10ms
  ts = in_ms(CLOCK_REALTIME,10); r = pthread_mutex_timedlock(&m,&ts);
  if (r != ETIMEDOUT) BUG("mutex timedlock rc=%d\n", r); if (now(CLOCK_MONOTONIC)-t0 < 10000000) BUG("mutex early %lld\n", now(CLOCK_MONOTONIC)-t0);
  if (now(CLOCK_MONOTONIC)-t0 > 49000000) BUG("mutex timedlock overslept: %lld\n", now(CLOCK_MONOTONIC)-t0);
  long long t1 = now(CLOCK_MONOTONIC);
  ts = in_ms(CLOCK_REALTIME,5); r = pthread_rwlock_timedrdlock(&rw,&ts);
  if (r != ETIMEDOUT) BUG("rw timedrd rc=%d\n", r); if (now(CLOCK_MONOTONIC)-t1 < 5000000) BUG("rw early\n");
  t1 = now(CLOCK_MONOTONIC);
  ts = in_ms(CLOCK_MONOTONIC,5); r = pthread_rwlock_clockwrlock(&rw,CLOCK_MONOTONIC,&ts);
  if (r != ETIMEDOUT) BUG("rw clockwr rc=%d\n", r); if (now(CLOCK_MONOTONIC)-t1 < 5000000) BUG("rw wr early\n");
  t1 = now(CLOCK_MONOTONIC);
  ts = in_ms(CLOCK_REALTIME,5); r = sem_timedwait(&s,&ts);
  if (r != -1 || errno != ETIMEDOUT) BUG("sem rc=%d\n", r); if (now(CLOCK_MONOTONIC)-t1 < 5000000) BUG("sem early\n");
  t1 = now(CLOCK_MONOTONIC);
  ts.tv_sec=0; ts.tv_nsec=5000000; r = syscall(SYS_futex,&fx,FUTEX_WAIT,0,&ts,0,0);
  if (r == -1 && errno == ETIMEDOUT) { if (now(CLOCK_MONOTONIC)-t1 < 5000000) BUG("futex early\n"); } else if (r != 0) BUG("futex rc=%d errno %d\n", r, errno);
  t1 = now(CLOCK_MONOTONIC);
  ts = in_ms(CLOCK_MONOTONIC,5); r = syscall(SYS_futex,&fx,FUTEX_WAIT_BITSET,0,&ts,0,FUTEX_BITSET_MATCH_ANY);
  if (r == -1 && errno == ETIMEDOUT) { if (now(CLOCK_MONOTONIC)-t1 < 5000000) BUG("futex bitset early\n"); } else if (r != 0) BUG("futex bitset rc=%d errno %d\n", r, errno);
  t1 = now(CLOCK_MONOTONIC);
  ts = in_ms(CLOCK_REALTIME,5); r = syscall(SYS_futex,&fx,FUTEX_WAIT_BITSET|FUTEX_CLOCK_REALTIME,0,&ts,0,FUTEX_BITSET_MATCH_ANY);
  if (r == -1 && errno == ETIMEDOUT) { if (now(CLOCK_MONOTONIC)-t1 < 5000000) BUG("futex bitset rt early\n"); } else if (r != 0) BUG("futex bitset rt rc=%d errno %d\n", r, errno);
  t1 = now(CLOCK_MONOTONIC);
  ts = in_ms(CLOCK_REALTIME,5); r = pthread_timedjoin_np(t,0,&ts);
  if (r != ETIMEDOUT) BUG("timedjoin rc=%d\n", r); if (now(CLOCK_MONOTONIC)-t1 < 5000000) BUG("join early\n");
  if (now(CLOCK_MONOTONIC)-t0 > 49000000) BUG("total overslept: %lld\n", now(CLOCK_MONOTONIC)-t0);
  // long timed attempts: must succeed (holder releases at 50ms), and before the deadline
  t1 = now(CLOCK_MONOTONIC);
  ts = in_ms(CLOCK_REALTIME,10000); r = pthread_mutex_timedlock(&m,&ts); if (r) BUG("mutex long rc=%d\n", r);
  ts = in_ms(CLOCK_REALTIME,10000); r = pthread_rwlock_timedwrlock(&rw,&ts); if (r) BUG("rw long rc=%d\n", r);
  ts = in_ms(CLOCK_REALTIME,10000); r = sem_timedwait(&s,&ts); if (r) BUG("sem long rc=%d\n", r);
  ts.tv_sec=10; ts.tv_nsec=0; while (!atomic_load(&fx)) { r = syscall(SYS_futex,&fx,FUTEX_WAIT,0,&ts,0,0); if (r==-1 && errno==ETIMEDOUT) BUG("futex long timed out\n"); }
  ts = in_ms(CLOCK_REALTIME,10000); r = pthread_timedjoin_np(t,0,&ts); if (r) BUG("join long rc=%d\n", r);
  long long el = now(CLOCK_MONOTONIC)-t0;
  if (el > 200000000LL) fprintf(stderr,"NOTE elapsed %lld ms (holder done at 100ms)\n", el/1000000);
  // clock_nanosleep abstime
  t1 = now(CLOCK_MONOTONIC); ts = in_ms(CLOCK_MONOTONIC,7); clock_nanosleep(CLOCK_MONOTONIC,TIMER_ABSTIME,&ts,0);
  if (now(CLOCK_MONOTONIC) < ts.tv_sec*1000000000LL+ts.tv_nsec) BUG("clock_nanosleep early\n");
  t1 = now(CLOCK_REALTIME); ts = in_ms(CLOCK_REALTIME,7); clock_nanosleep(CLOCK_REALTIME,TIMER_ABSTIME,&ts,0);
  if (now(CLOCK_REALTIME) < ts.tv_sec*1000000000LL+ts.tv_nsec) BUG("clock_nanosleep rt early\n");
  if (now(CLOCK_REALTIME)-t1 > 9000000) BUG("clock_nanosleep rt late %lld\n",now(CLOCK_REALTIME)-t1 );
  return 0; }
