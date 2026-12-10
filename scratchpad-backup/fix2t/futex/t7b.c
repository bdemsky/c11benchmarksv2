#include <semaphore.h>
#include <pthread.h>
#include <assert.h>
sem_t s;
int main(){ 
  sem_init(&s,0,1); sem_wait(&s); sem_destroy(&s);
  sem_init(&s,0,1); assert(sem_trywait(&s)==0); return 0; }
