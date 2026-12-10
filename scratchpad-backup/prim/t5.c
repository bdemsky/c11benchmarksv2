// bounded tryjoin polling, then tell the thread to stop
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
#include <semaphore.h>
sem_t s;
void *t(void *a){ sem_wait(&s); return 0; }
int main(){ pthread_t a; sem_init(&s,0,0); pthread_create(&a,0,t,0);
  int joined=0;
  for (int i=0;i<3 && !joined;i++) joined = (pthread_tryjoin_np(a,0)==0);
  if (!joined) { sem_post(&s); pthread_join(a,0); }
  return 0; }
