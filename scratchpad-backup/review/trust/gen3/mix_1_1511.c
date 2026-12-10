#include <pthread.h>
#include <stdatomic.h>
atomic_int v[3];
void *t0(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[1],2,memory_order_seq_cst);
  atomic_store_explicit(&v[1],1,memory_order_seq_cst);
  if (r==2) atomic_store_explicit(&v[0],1,memory_order_relaxed);
  if (r==0) r=atomic_load_explicit(&v[2],memory_order_relaxed);
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_release);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  if (r==2) r=atomic_exchange_explicit(&v[1],1,memory_order_relaxed);
  atomic_thread_fence(memory_order_acq_rel);
  r=atomic_fetch_add_explicit(&v[1],1,memory_order_acq_rel);
  atomic_store_explicit(&v[0],2,memory_order_relaxed);
  atomic_store_explicit(&v[0],2,memory_order_release);
  if (r==0) r=atomic_fetch_add_explicit(&v[2],1,memory_order_acq_rel);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  return 0;}
