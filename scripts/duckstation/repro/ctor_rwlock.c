/* A static constructor (as in libgnutls.so.30, pulled in through libcurl) takes a
 * global pthread_rwlock_t for reading, releases it, then takes it for writing,
 * before main and before any thread exists. */
#include <pthread.h>
#include <stdio.h>
static pthread_rwlock_t lk = PTHREAD_RWLOCK_INITIALIZER;
static int g;
__attribute__((constructor)) static void init(void) {
  pthread_rwlock_rdlock(&lk); int x = g; pthread_rwlock_unlock(&lk);
  pthread_rwlock_wrlock(&lk); g = x + 1; pthread_rwlock_unlock(&lk);
}
static void *thr(void *a) { return a; }
int main(void) {
  pthread_t t; pthread_create(&t, 0, thr, 0); pthread_join(t, 0);
  printf("g=%d\n", g);
  return 0;
}
