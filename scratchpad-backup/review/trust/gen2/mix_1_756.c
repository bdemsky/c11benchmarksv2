#include <pthread.h>
#include <stdatomic.h>
atomic_int v[2];
void *t0(void *a){ int r=0,e; (void)e;
  r=atomic_exchange_explicit(&v[0],1,memory_order_release);
  if (r==2) atomic_store_explicit(&v[1],1,memory_order_release);
  atomic_thread_fence(memory_order_release);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  r=atomic_load_explicit(&v[1],memory_order_acquire);
  if (r==0) {e=0; r=atomic_compare_exchange_strong_explicit(&v[0],&e,2,memory_order_acq_rel,memory_order_acquire)?5:e;}
  return 0;}
void *t2(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[0],1,memory_order_relaxed);
  r=atomic_load_explicit(&v[1],memory_order_seq_cst);
  atomic_thread_fence(memory_order_relaxed);
  return 0;}
int main(){ pthread_t t[3];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_create(&t[2],0,t2,0);
  return 0;}
