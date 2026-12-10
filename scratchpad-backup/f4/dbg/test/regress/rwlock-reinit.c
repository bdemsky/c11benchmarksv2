// EXPECT: -x1000 => Number of buggy executions: 0
// EXPECT: -g => TruSt: complete executions: 4
// EXPECT: -g => TruSt: buggy executions: 0
// TIMEOUT: 120
// An rwlock initialized again at the same address: pthread_rwlock_init
// cleared the words with plain stores, and fuzzing reads could still pick
// the first round's writes, so a reader got in beside the writer or an
// unlock found the word not held (about 1 in 500 executions; review
// round 3, finding 5).  The words are now cleared with modelled stores.
#include <pthread.h>
#include <assert.h>
pthread_rwlock_t grw; int v; int inside;
void *t(void *a){ pthread_rwlock_t *rw = a;
  pthread_rwlock_wrlock(rw); inside = 1; v++; inside = 0; pthread_rwlock_unlock(rw); return 0; }
void round_(pthread_rwlock_t *rw){ pthread_t p;
  pthread_rwlock_init(rw,0);
  pthread_create(&p,0,t,rw);
  pthread_rwlock_rdlock(rw); int r = v; assert(!inside); pthread_rwlock_unlock(rw);
  pthread_join(p,0);
  pthread_rwlock_destroy(rw);
}
int main(){ round_(&grw); round_(&grw); return 0; }
