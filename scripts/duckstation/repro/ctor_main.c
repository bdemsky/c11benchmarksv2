#include <pthread.h>
#include <stdio.h>
extern int ctor_g;
static void *thr(void *a) { return a; }
int main(void) {
  pthread_t t; pthread_create(&t, 0, thr, 0); pthread_join(t, 0);
  printf("ctor_g=%d\n", ctor_g);
  return 0;
}
