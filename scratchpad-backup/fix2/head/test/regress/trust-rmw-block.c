// TruSt (-g): RMW atomicity makes a write and the chain of RMWs reading it
// one block in coherence.  Here t2's fetch_add reads init and t1's exchange
// reads the fetch_add, so t0's store of 2 is co-after the exchange; the
// co-maximal kept write when t1's store revisits t0's exchange is t0's
// store, which t0's exchange reads.  maxKeptWrite() only propagated "has
// some successor" along RMWs, missed this, picked t1's exchange, rejected
// the revisit and lost an execution (29 of GenMC's 30).
// EXPECT: -g => TruSt: complete executions: 30$
#include <pthread.h>
#include <stdatomic.h>
atomic_int v[1];
void *t0(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[0],2,memory_order_relaxed);
  r=atomic_exchange_explicit(&v[0],2,memory_order_relaxed);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  r=atomic_exchange_explicit(&v[0],2,memory_order_acquire);
  atomic_store_explicit(&v[0],1,memory_order_relaxed);
  return 0;}
void *t2(void *a){ int r=0,e; (void)e;
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_acq_rel);
  return 0;}
int main(){ pthread_t t[3];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_create(&t[2],0,t2,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  pthread_join(t[2],0);
  int q=atomic_load(&v[0]); (void)q;
  return 0;}
