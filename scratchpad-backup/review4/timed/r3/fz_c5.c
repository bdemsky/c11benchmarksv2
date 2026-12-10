#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
static long long now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec*1000000000LL+t.tv_nsec; }
void *thr(void *a){ return 0; }
int main(){ long long t0 = now(); usleep(20000); long long t1 = now();
  if (t1 - t0 < 20000000) fprintf(stderr,"BUG: before the first thread, usleep(20 ms) took %lld ns of the program's clock\n", t1-t0);
  struct timespec ts = {0, 20000000}; nanosleep(&ts, 0); long long t2 = now();
  if (t2 - t1 < 20000000) fprintf(stderr,"BUG: nanosleep(20 ms) took %lld ns\n", t2-t1);
  pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
  t0 = now(); usleep(20000); t1 = now();
  if (t1 - t0 < 20000000) fprintf(stderr,"BUG: after: usleep(20 ms) took %lld ns\n", t1-t0);
  return 0; }
