/* Minimal repro: POSIX semaphores are not modelled by C11Tester. The waiter blocks in
 * the real futex while it owns the model's turn, so the poster never runs: hang. */
#include <pthread.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <stdio.h>
static sem_t s;
static atomic_int ready;
static void *waiter(void *a) { atomic_store(&ready, 1); sem_wait(&s); return 0; }
int main(void) {
  sem_init(&s, 0, 0);
  pthread_t t; pthread_create(&t, 0, waiter, 0);
  while (!atomic_load(&ready)) ;          /* waiter is about to block in sem_wait */
  sem_post(&s);
  pthread_join(t, 0);
  printf("ok\n");
  return 0;
}
