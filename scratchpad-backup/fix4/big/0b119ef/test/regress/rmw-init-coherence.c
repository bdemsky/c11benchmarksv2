/* A CAS that reads the initial value is mo-before every other write, so
 * t0's store comes after it and t0 always reads back its own 2.  Broke
 * when initial values were converted on the first atomic store: the edge
 * init -> store was implied by clocks only, so it was not stored and was
 * lost when the CAS took over init's edges; t0 then read 3. */
// EXPECT: -x2000 => Number of buggy executions: 0
// EXPECT: -g => TruSt: complete executions: 2
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int v;
void *t0(void *a){ int r;
  atomic_store_explicit(&v,2,memory_order_relaxed);
  r=atomic_load_explicit(&v,memory_order_acquire);
  assert(r==2);
  return 0;}
void *t1(void *a){ int e=0;
  atomic_compare_exchange_strong_explicit(&v,&e,3,memory_order_acq_rel,memory_order_acquire);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_join(t[0],0); pthread_join(t[1],0);
  return 0;}
