#include <pthread.h>
#include <stdio.h>
#include <string.h>
static void *thr(void *a) { return 0; }
int main() {
  pthread_t t; pthread_create(&t, 0, thr, 0); pthread_join(t, 0);
  pthread_mutex_t m;
  memset(&m, 0x01, sizeof m);        /* e.g. reused stack memory */
  pthread_mutex_init(&m, NULL);
  pthread_mutex_lock(&m); pthread_mutex_unlock(&m);
  int r = pthread_mutex_destroy(&m);  /* glibc, not intercepted */
  printf("destroy returned %d\n", r);
  return 0;
}
