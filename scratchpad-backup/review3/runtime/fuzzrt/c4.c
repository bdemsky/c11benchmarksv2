// deadline from timespec_get (C11) after the program has slept: virtual time is ahead of the real clock
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <errno.h>
#include <unistd.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; int ready;
void *thr(void *a){ usleep(10000); pthread_mutex_lock(&m); ready=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0);
  sleep(30);                                  // e.g. a warm-up; virtual time jumps 30 s
  pthread_mutex_lock(&m); ready = 0; pthread_mutex_unlock(&m);
  pthread_join(t,0); pthread_create(&t,0,thr,0);
  struct timespec ts; timespec_get(&ts, TIME_UTC); ts.tv_sec += 5;   // 5 s from now
  pthread_mutex_lock(&m); int r = 0;
  while (!ready && r == 0) r = pthread_cond_timedwait(&c,&m,&ts);
  pthread_mutex_unlock(&m);
  if (r) { fprintf(stderr,"BUG: 5 s timed wait timed out (rc=%d) though signalled after 10 ms\n", r); abort(); }
  pthread_join(t,0); return 0; }
