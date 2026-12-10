/* Sequence of DuckStation's ThreadingSharedMutex.TryLock (common-tests), with pthread_rwlock directly. */
#include <pthread.h>
#include <stdio.h>
static pthread_rwlock_t rw;
static int a, b, c, d, e;
static void *t1(void *x) { a = pthread_rwlock_trywrlock(&rw); b = pthread_rwlock_tryrdlock(&rw); return x; }
static void *t2(void *x) { c = pthread_rwlock_tryrdlock(&rw); if (!c) pthread_rwlock_unlock(&rw); d = pthread_rwlock_trywrlock(&rw); return x; }
int main(void) {
  pthread_t th;
  pthread_rwlock_init(&rw, 0);
  int r0 = pthread_rwlock_trywrlock(&rw);
  pthread_create(&th, 0, t1, 0); pthread_join(th, 0);
  pthread_rwlock_unlock(&rw);
  printf("phase 1: %d %d %d (expect 0 16 16)\n", r0, a, b); fflush(stdout);
  e = pthread_rwlock_tryrdlock(&rw);
  pthread_create(&th, 0, t2, 0); pthread_join(th, 0);
  pthread_rwlock_unlock(&rw);
  printf("phase 2: %d %d %d (expect 0 0 16)\n", e, c, d);
  pthread_rwlock_destroy(&rw);
  return 0;
}
