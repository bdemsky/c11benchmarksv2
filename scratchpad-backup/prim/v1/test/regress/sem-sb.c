// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: 3
// EXPECT: -x200 => Number of buggy executions: 0
// Store buffering through semaphores: POSIX semaphore functions
// synchronize memory, and fuzzing runs them under a model mutex, but in -g
// post was a release increment and trywait an acquire read, so both
// trywaits could fail.  -g semaphore operations are now seq_cst.
#include <pthread.h>
#include <semaphore.h>
#include <assert.h>
sem_t a, b; int r1, r2;
void *t1(void *x){ sem_post(&a); r1 = sem_trywait(&b); return 0; }
void *t2(void *x){ sem_post(&b); r2 = sem_trywait(&a); return 0; }
int main(){ pthread_t p,q; sem_init(&a,0,0); sem_init(&b,0,0);
  pthread_create(&p,0,t1,0); pthread_create(&q,0,t2,0); pthread_join(p,0); pthread_join(q,0);
  assert(r1==0 || r2==0); return 0; }
