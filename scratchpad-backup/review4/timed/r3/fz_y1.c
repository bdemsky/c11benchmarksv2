// yield until a deadline while the other thread is blocked on a mutex we hold
#include <pthread.h>
#include <stdio.h>
#include <time.h>
#include <sched.h>
#include <stdatomic.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
static long long now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec*1000000000LL+t.tv_nsec; }
void *thr(void *a){ pthread_mutex_lock(&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_mutex_lock(&m); pthread_create(&t,0,thr,0);
  long long d = now() + 100000000LL; // 100 ms
  while (now() < d) sched_yield();
  pthread_mutex_unlock(&m); pthread_join(t,0); printf("done\n"); return 0; }
