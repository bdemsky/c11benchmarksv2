/* Smaller: main holds a read lock; a thread's tryrdlock succeeds, it unlocks, then trywrlock -> model reports deadlock. */
#include <pthread.h>
#include <stdio.h>
static pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
static int c, d;
static void *t2(void *x) { c = pthread_rwlock_tryrdlock(&rw); if (!c) pthread_rwlock_unlock(&rw); d = pthread_rwlock_trywrlock(&rw); return x; }
static void *nop(void *x) { return x; }
int main(void) {
  pthread_t th;
  pthread_create(&th, 0, nop, 0); pthread_join(th, 0);   /* start the model first */
  int e = pthread_rwlock_tryrdlock(&rw);
  pthread_create(&th, 0, t2, 0); pthread_join(th, 0);
  printf("%d %d %d (expect 0 0 16)\n", e, c, d);
  pthread_rwlock_unlock(&rw);
  return 0;
}
