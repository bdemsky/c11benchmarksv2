// same with timedwrlock: must time out
#include <pthread.h>
#include <stdio.h>
#include <errno.h>
#include <time.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int res = -1;
void *t(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_nsec += 1000000; if (ts.tv_nsec >= 1000000000) { ts.tv_sec++; ts.tv_nsec -= 1000000000; }
  res = pthread_rwlock_timedwrlock(&rw,&ts); if (res == 0) pthread_rwlock_unlock(&rw); return 0; }
int main(){ pthread_t p;
  pthread_rwlock_rdlock(&rw);
  pthread_create(&p,0,t,0);
  pthread_join(p,0);
  pthread_rwlock_unlock(&rw);
  dprintf(2,"res=%d\n",res);
  assert(res == ETIMEDOUT);
  return 0; }
