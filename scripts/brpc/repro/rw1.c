#include <pthread.h>
#include <stdio.h>
static pthread_rwlock_t g = PTHREAD_RWLOCK_INITIALIZER;
static void *thr(void *a) { pthread_rwlock_rdlock(&g); pthread_rwlock_unlock(&g); return 0; }
int main() {
  pthread_rwlock_wrlock(&g);
  pthread_rwlock_unlock(&g);
  pthread_rwlock_wrlock(&g);
  pthread_rwlock_unlock(&g);
  printf("main done locking\n");
  pthread_t t; pthread_create(&t, 0, thr, 0); pthread_join(t, 0);
  return 0;
}
