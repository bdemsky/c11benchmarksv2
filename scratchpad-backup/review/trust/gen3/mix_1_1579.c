#include <pthread.h>
#include <stdatomic.h>
atomic_int v[2];
void *t0(void *a){ int r=0,e; (void)e;
  {e=1; r=atomic_compare_exchange_strong_explicit(&v[1],&e,3,memory_order_relaxed,memory_order_relaxed)?5:e;}
  if (r==0) atomic_store_explicit(&v[1],1,memory_order_relaxed);
  atomic_thread_fence(memory_order_relaxed);
  if (r==0) {e=0; r=atomic_compare_exchange_strong_explicit(&v[0],&e,2,memory_order_seq_cst,memory_order_seq_cst)?5:e;}
  r=atomic_fetch_add_explicit(&v[1],1,memory_order_acq_rel);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_seq_cst);
  if (r==0) r=atomic_fetch_add_explicit(&v[1],1,memory_order_acquire);
  {e=0; r=atomic_compare_exchange_strong_explicit(&v[0],&e,1,memory_order_seq_cst,memory_order_seq_cst)?5:e;}
  if (r==1) {e=2; r=atomic_compare_exchange_strong_explicit(&v[0],&e,3,memory_order_relaxed,memory_order_relaxed)?5:e;}
  atomic_store_explicit(&v[0],2,memory_order_release);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  return 0;}
