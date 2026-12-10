/* A daemon worker sleeps on a condition variable forever (idle thread pool);
 * main returns normally once the worker is waiting.  Natively the process
 * exits 0.  Does C11Tester report "Deadlock detected" for the parked worker? */
#include <pthread.h>
#include <stdio.h>
static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t c = PTHREAD_COND_INITIALIZER;
static int work, waiting;
static void *worker(void *a) {
  pthread_mutex_lock(&m);
  waiting = 1;
  while (!work) pthread_cond_wait(&c, &m);
  pthread_mutex_unlock(&m);
  return 0;
}
int main() {
  pthread_t t; pthread_create(&t, 0, worker, 0);
  for (;;) {                       /* wait until the worker is inside cond_wait */
    pthread_mutex_lock(&m);
    int w = waiting;
    pthread_mutex_unlock(&m);
    if (w) break;
  }
  printf("main done\n");
  return 0;
}
