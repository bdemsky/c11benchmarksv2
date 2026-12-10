/* Minimal repro: detached threads end with pthread_exit(); main waits on a condvar. */
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t cv = PTHREAD_COND_INITIALIZER;
int done;
atomic_int x;
void *f(void *a) {
  for (int i = 0; i < 5; i++) atomic_fetch_add(&x, 1);
  pthread_mutex_lock(&mu); done++; pthread_cond_broadcast(&cv); pthread_mutex_unlock(&mu);
  pthread_exit(NULL);
}
int main(void) {
  pthread_attr_t attr; pthread_t t;
  pthread_attr_init(&attr);
  pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
  for (int i = 0; i < 2; i++) pthread_create(&t, &attr, f, 0);
  pthread_mutex_lock(&mu); while (done < 2) pthread_cond_wait(&cv, &mu); pthread_mutex_unlock(&mu);
  for (int i = 0; i < 20; i++) atomic_load(&x);
  printf("x=%d\n", atomic_load(&x));
  return 0;
}
