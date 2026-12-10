// trywait polling loop
#include <pthread.h>
#include <semaphore.h>
#include <sched.h>
sem_t s;
void *p(void *a){ sem_post(&s); return 0; }
int main(){ pthread_t a; sem_init(&s,0,0); pthread_create(&a,0,p,0);
  while (sem_trywait(&s) != 0)
#ifdef YIELD
    sched_yield()
#endif
    ;
  pthread_join(a,0); return 0; }
