#include <pthread.h>
#include <stdatomic.h>
atomic_int v[3];
void *t0(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[2],2,memory_order_seq_cst);
  atomic_store_explicit(&v[1],2,memory_order_seq_cst);
  r=atomic_load_explicit(&v[2],memory_order_seq_cst);
  if (r==1) {e=0; r=atomic_compare_exchange_strong_explicit(&v[2],&e,2,memory_order_acq_rel,memory_order_acquire)?5:e;}
  r=atomic_load_explicit(&v[0],memory_order_relaxed);
  r=atomic_exchange_explicit(&v[2],1,memory_order_acquire);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[0],1,memory_order_relaxed);
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_relaxed);
  r=atomic_fetch_add_explicit(&v[2],1,memory_order_acq_rel);
  r=atomic_load_explicit(&v[2],memory_order_relaxed);
  r=atomic_load_explicit(&v[0],memory_order_acquire);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  return 0;}
