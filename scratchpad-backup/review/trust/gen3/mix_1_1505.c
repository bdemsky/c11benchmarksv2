#include <pthread.h>
#include <stdatomic.h>
atomic_int v[1];
void *t0(void *a){ int r=0,e; (void)e;
  r=atomic_load_explicit(&v[0],memory_order_relaxed);
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_acq_rel);
  if (r==0) {e=0; r=atomic_compare_exchange_strong_explicit(&v[0],&e,3,memory_order_seq_cst,memory_order_seq_cst)?5:e;}
  if (r==2) r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  if (r==0) atomic_store_explicit(&v[0],2,memory_order_release);
  atomic_thread_fence(memory_order_acq_rel);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  if (r==0) r=atomic_load_explicit(&v[0],memory_order_acquire);
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  if (r==1) atomic_store_explicit(&v[0],1,memory_order_release);
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  atomic_thread_fence(memory_order_acq_rel);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  return 0;}
