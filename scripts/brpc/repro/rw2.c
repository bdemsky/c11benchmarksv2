#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static void *thr(void *a) { return 0; }
int main() {
  pthread_rwlock_t *l = malloc(sizeof *l);
  memset(l, 0x55, sizeof *l);           /* dirty heap memory */
  pthread_rwlock_init(l, NULL);          /* first model call: model starts here */
  pthread_rwlock_wrlock(l);
  pthread_rwlock_unlock(l);
  printf("locked+unlocked\n");
  pthread_t t; pthread_create(&t, 0, thr, 0); pthread_join(t, 0);
  return 0;
}
