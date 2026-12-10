/* Minimal repro: a thread that ends with pthread_exit() instead of returning. */
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
atomic_int x;
void *f(void *a) { atomic_fetch_add(&x, 1); pthread_exit(NULL); }
int main(void) {
  pthread_t t[2];
  for (int i = 0; i < 2; i++) pthread_create(&t[i], 0, f, 0);
  for (int i = 0; i < 20; i++) atomic_load(&x);
  for (int i = 0; i < 2; i++) pthread_join(t[i], 0);
  printf("x=%d\n", atomic_load(&x));
  return 0;
}
