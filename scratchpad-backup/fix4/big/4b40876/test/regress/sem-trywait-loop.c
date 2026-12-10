// EXPECT: -g => TruSt: complete executions: 3
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x50 => Number of buggy executions: 0
// TIMEOUT: 60
// A sem_trywait retry loop never blocked in -g: each failed trywait read
// the count again, so the loop ran to the event bound.  Failures that
// repeat at the call site with no write in between now block after -T
// (default 2) of them, like a spin loop: the trywait succeeds at its
// first, second or third try.
#include <pthread.h>
#include <semaphore.h>
#include <sched.h>
sem_t s;
void *p(void *a){ sem_post(&s); return 0; }
int main(){ pthread_t a; sem_init(&s,0,0); pthread_create(&a,0,p,0);
  while (sem_trywait(&s) != 0)
#ifdef YIELD
    sched_yield()
#endif
    ;
  pthread_join(a,0); return 0; }
