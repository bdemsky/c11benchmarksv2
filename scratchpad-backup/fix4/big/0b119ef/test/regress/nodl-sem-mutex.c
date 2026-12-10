// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: 36
/* a semaphore used as a mutex by three threads */
#include <pthread.h>
#include <semaphore.h>
#include <assert.h>
sem_t s; int x;
void *t(void *a){ sem_wait(&s); x++; sem_post(&s); return 0; }
int main(){ pthread_t x_[3]; sem_init(&s,0,1);
 for(int i=0;i<3;i++) pthread_create(&x_[i],0,t,0); for(int i=0;i<3;i++) pthread_join(x_[i],0); assert(x==3); return 0; }
