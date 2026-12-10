/* main write-locks an rwlock; a second thread's trywrlock/tryrdlock must fail with EBUSY. */
#include <pthread.h>
#include <stdio.h>
static pthread_rwlock_t rw;
static int r1, r2;
static void *t(void *a) { r1 = pthread_rwlock_trywrlock(&rw); r2 = pthread_rwlock_tryrdlock(&rw); return a; }
int main(void) {
  pthread_rwlock_init(&rw, 0);
  int r0 = pthread_rwlock_trywrlock(&rw);
  pthread_t th; pthread_create(&th, 0, t, 0); pthread_join(th, 0);
  printf("main trywrlock %d, thread trywrlock %d tryrdlock %d (expect 0 16 16)\n", r0, r1, r2);
  pthread_rwlock_unlock(&rw);
  return 0;
}
