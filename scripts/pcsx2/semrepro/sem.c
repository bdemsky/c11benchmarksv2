/* C11Tester repro: POSIX semaphores (sem_wait/sem_post) are not intercepted.
   PCSX2's Threading::KernelSemaphore (used by MTGS/MTVU wakeups) is sem_t.
   The waiter announces itself and then blocks in sem_wait (a kernel futex);
   the model cannot switch to main, which would post, so the run hangs. */
#include <pthread.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <stdio.h>
static sem_t s;
static atomic_int ready;
static void *waiter(void *a) { atomic_store(&ready, 1); sem_wait(&s); return a; }
int main(void) {
  sem_init(&s, 0, 0);
  pthread_t t; pthread_create(&t, NULL, waiter, NULL);
  while (!atomic_load(&ready)) ;
  sem_post(&s); pthread_join(t, NULL);
  printf("ok\n"); return 0; }
