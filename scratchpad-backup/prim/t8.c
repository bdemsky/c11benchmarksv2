// timedjoin with grace period, then ask the thread to stop
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
#include <time.h>
#include <semaphore.h>
sem_t s;
void *t(void *a){ sem_wait(&s); return 0; }
int main(){ pthread_t a; sem_init(&s,0,0); pthread_create(&a,0,t,0);
  struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_nsec += 1000000; if (ts.tv_nsec>=1000000000){ts.tv_nsec-=1000000000;ts.tv_sec++;}
  if (pthread_timedjoin_np(a,0,&ts)==ETIMEDOUT) { sem_post(&s); pthread_join(a,0); }
  return 0; }
