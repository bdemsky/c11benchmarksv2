// worker loop with stop flag + sem_timedwait; never a deadlock
#include <pthread.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <time.h>
sem_t s; atomic_int stop;
void *w(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=1;
  while (!atomic_load(&stop)) { if (sem_timedwait(&s,&ts)==0) {} }
  return 0; }
int main(){ pthread_t a; sem_init(&s,0,0); pthread_create(&a,0,w,0);
  atomic_store(&stop,1); pthread_join(a,0); return 0; }
