// main (canonical thread 1, owner of the first lock word) holds a read lock;
// another thread's trywrlock must fail with EBUSY, not block.
#include <pthread.h>
#include <stdio.h>
#include <errno.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int res = -1;
void *t(void *a){ res = pthread_rwlock_trywrlock(&rw); if (res == 0) pthread_rwlock_unlock(&rw); return 0; }
int main(){ pthread_t p;
  pthread_rwlock_rdlock(&rw);
  pthread_create(&p,0,t,0);
  pthread_join(p,0);           // joins while holding the read lock: fine natively
  pthread_rwlock_unlock(&rw);
  dprintf(2,"res=%d\n",res);
  assert(res == EBUSY);
  return 0; }
