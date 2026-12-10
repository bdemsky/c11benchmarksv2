// re-initialised semaphore
#include <semaphore.h>
#include <pthread.h>
sem_t s;
void *t(void*a){return 0;}
int main(){ pthread_t a; pthread_create(&a,0,t,0);
  sem_init(&s,0,1); sem_wait(&s); sem_destroy(&s);
  sem_init(&s,0,1); sem_wait(&s); pthread_join(a,0); return 0; }
