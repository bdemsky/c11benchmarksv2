// EXPECT: -g => TruSt: complete executions: 1
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x30 => Number of buggy executions: 0
// TIMEOUT: 60
// main (thread 1, which owns the first lock word) holds a read lock while
// another thread's trywrlock and timedwrlock must fail (EBUSY, ETIMEDOUT):
// they took the first word's reader count for a writer's transient mark
// and waited for it, so main's join deadlocked (review round 3, finding 4).
#include <pthread.h>
#include <errno.h>
#include <time.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int r1 = -1, r2 = -1;
void *t(void *a){
  r1 = pthread_rwlock_trywrlock(&rw); if (r1 == 0) pthread_rwlock_unlock(&rw);
  struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts); ts.tv_sec += 1;
  r2 = pthread_rwlock_timedwrlock(&rw, &ts); if (r2 == 0) pthread_rwlock_unlock(&rw);
  return 0; }
int main(){ pthread_t p;
  pthread_rwlock_rdlock(&rw);
  pthread_create(&p,0,t,0);
  pthread_join(p,0);
  pthread_rwlock_unlock(&rw);
  assert(r1 == EBUSY && r2 == ETIMEDOUT);
  return 0; }
