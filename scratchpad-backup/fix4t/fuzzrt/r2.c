// deterministic return-value checks: a held lock makes try fail; free lock makes try succeed
#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <semaphore.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
sem_t a,b;
void *holder(void *x){ long wr=(long)x;
  if (wr) pthread_rwlock_wrlock(&rw); else pthread_rwlock_rdlock(&rw);
  sem_post(&a); sem_wait(&b);
  pthread_rwlock_unlock(&rw); sem_post(&a); return 0; }
void *tryer(void *x){ long wr_held=(long)x; int r;
  r = pthread_rwlock_trywrlock(&rw); if (r != EBUSY) BUG("trywr on held lock: %d (wr_held=%ld)\n", r, wr_held);
  r = pthread_rwlock_tryrdlock(&rw);
  if (wr_held) { if (r != EBUSY) BUG("tryrd on write-held: %d\n", r); }
  else { if (r != 0) BUG("tryrd on read-held: %d\n", r); pthread_rwlock_unlock(&rw); }
  return 0; }
int main(){ sem_init(&a,0,0); sem_init(&b,0,0);
  for (long wr=0; wr<2; wr++){ pthread_t h,t[3]; pthread_create(&h,0,holder,(void*)wr); sem_wait(&a);
    int r = pthread_rwlock_trywrlock(&rw); if (r != EBUSY) BUG("main trywr on held: %d\n", r);
    for (int i=0;i<3;i++) pthread_create(&t[i],0,tryer,(void*)wr);
    for (int i=0;i<3;i++) pthread_join(t[i],0);
    sem_post(&b); sem_wait(&a);
    r = pthread_rwlock_trywrlock(&rw); if (r != 0) BUG("main trywr on free: %d\n", r);
    r = pthread_rwlock_tryrdlock(&rw); if (r != EBUSY) BUG("main tryrd while self write-holds: %d\n", r);
    pthread_rwlock_unlock(&rw);
    pthread_join(h,0); }
  return 0; }
