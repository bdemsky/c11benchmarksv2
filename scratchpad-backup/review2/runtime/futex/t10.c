// sem: both outcomes of a timed wait racing with a post
#include <pthread.h>
#include <semaphore.h>
#include <time.h>
#include <assert.h>
#include <stdio.h>
sem_t s; int got;
void *p(void *a){ sem_post(&s); return 0; }
int main(){ pthread_t a; sem_init(&s,0,0); pthread_create(&a,0,p,0);
  struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts);
  got = (sem_timedwait(&s,&ts)==0);
  pthread_join(a,0); int v; sem_getvalue(&s,&v); assert(v == (got?0:1)); printf("got=%d\n",got); return 0; }
