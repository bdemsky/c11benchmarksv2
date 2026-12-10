// huge deadlines
#include <pthread.h>
#include <stdio.h>
#include <time.h>
#include <errno.h>
#include <unistd.h>
#include <limits.h>
#include <semaphore.h>
#include <stdint.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER;
pthread_mutex_t m2 = PTHREAD_MUTEX_INITIALIZER;
sem_t s; int ready;
void *thr(void *a){ usleep(1000); pthread_mutex_lock(&m); ready=1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m); sem_post(&s); usleep(1000); pthread_mutex_unlock(&m2); return 0; }
int main(int argc,char**argv){ pthread_t t; sem_init(&s,0,0); pthread_mutex_lock(&m2);
  pthread_create(&t,0,thr,0);
  struct timespec ts = { WHICH, 0 };
  pthread_mutex_lock(&m); int r=0;
  while(!ready && r==0) r = pthread_cond_timedwait(&c,&m,&ts);
  pthread_mutex_unlock(&m);
  if (r) fprintf(stderr,"BUG cond rc=%d with infinite deadline\n", r);
  r = sem_timedwait(&s,&ts); if (r) fprintf(stderr,"BUG sem rc=%d errno=%d\n", r, errno);
  r = pthread_mutex_timedlock(&m2,&ts); if (r) fprintf(stderr,"BUG mutex timedlock rc=%d\n", r);
  pthread_join(t,0); printf("ok\n"); return 0; }
