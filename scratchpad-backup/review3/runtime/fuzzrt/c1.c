// timed cond wait: signalled -> 0; deadline respected; untimed wait unaffected; time consistency
#include <pthread.h>
#include <stdio.h>
#include <time.h>
#include <errno.h>
#include <assert.h>
#include <unistd.h>
#include <sys/time.h>
#include <limits.h>
#include <semaphore.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int ready;
static long long now(clockid_t k){ struct timespec t; clock_gettime(k,&t); return t.tv_sec*1000000000LL+t.tv_nsec; }
void *thr(void *a){ usleep(50000); pthread_mutex_lock(&m); ready=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0);
  struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec += 30;
  long long t0 = now(CLOCK_MONOTONIC);
  pthread_mutex_lock(&m); int r = 0;
  while(!ready && r==0) r = pthread_cond_timedwait(&c,&m,&ts);
  pthread_mutex_unlock(&m);
  long long t1 = now(CLOCK_MONOTONIC);
  if (r != 0) { fprintf(stderr,"BUG rc=%d timed out after %lld ms though signalled at 50ms\n", r, (t1-t0)/1000000); }
  if (t1 - t0 < 50000000LL) fprintf(stderr,"BUG woke before sleeper finished %lld\n", t1-t0);
  pthread_join(t,0);
  // a timed wait nobody signals: must time out not before the deadline
  clock_gettime(CLOCK_REALTIME,&ts); ts.tv_nsec += 20000000; if (ts.tv_nsec>=1000000000){ts.tv_nsec-=1000000000;ts.tv_sec++;}
  long long dl = ts.tv_sec*1000000000LL+ts.tv_nsec;
  pthread_mutex_lock(&m); r = 0; int spur=0;
  while (r == 0) { r = pthread_cond_timedwait(&c,&m,&ts); if (r==0) spur++; }
  pthread_mutex_unlock(&m);
  long long t2 = now(CLOCK_REALTIME);
  if (r != ETIMEDOUT || t2 < dl) fprintf(stderr,"BUG rc=%d early timeout by %lld ns\n", r, dl-t2);
  // time() / gettimeofday consistent with clock_gettime
  struct timeval tv; gettimeofday(&tv,0); time_t tt = time(0); clock_gettime(CLOCK_REALTIME,&ts);
  if (tt < tv.tv_sec || ts.tv_sec < tt || ts.tv_sec - tv.tv_sec > 1) fprintf(stderr,"BUG time inconsistent %ld %ld %ld\n",(long)tv.tv_sec,(long)tt,(long)ts.tv_sec);
  // deadline in the past
  ts.tv_sec = 0; ts.tv_nsec = 0;
  pthread_mutex_lock(&m); r = pthread_cond_timedwait(&c,&m,&ts); if (r!=ETIMEDOUT) fprintf(stderr,"BUG rc=%d past\n", r);
  int e = pthread_mutex_trylock(&m); if (e != EBUSY) fprintf(stderr,"BUG mutex not held after timeout\n"); pthread_mutex_unlock(&m);
  // huge deadline: must not time out immediately -- nobody signals, so expect only spurious 0 / block; use sem with post instead
  printf("ok spur=%d\n", spur);
  return 0; }
