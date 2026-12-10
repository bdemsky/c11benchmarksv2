// sem producer/consumer, mixed timed/untimed waiters
#include <pthread.h>
#include <semaphore.h>
#include <time.h>
#include <assert.h>
#include <stdatomic.h>
sem_t s; atomic_int got;
void *c(void *a){ sem_wait(&s); atomic_fetch_add(&got,1); return 0; }
void *ct(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_nsec+=200000; if(ts.tv_nsec>=1000000000){ts.tv_nsec-=1000000000;ts.tv_sec++;}
  while (sem_timedwait(&s,&ts)!=0) ; atomic_fetch_add(&got,1); return 0; }
void *p(void *a){ sem_post(&s); sem_post(&s); return 0; }
int main(){ pthread_t x[5]; sem_init(&s,0,0);
  pthread_create(&x[0],0,c,0); pthread_create(&x[1],0,c,0); pthread_create(&x[2],0,ct,0); pthread_create(&x[3],0,ct,0);
  pthread_create(&x[4],0,p,0); sem_post(&s); sem_post(&s);
  for(int i=0;i<5;i++) pthread_join(x[i],0); assert(got==4); int v; sem_getvalue(&s,&v); assert(v==0); return 0; }
