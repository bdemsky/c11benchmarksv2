#include <pthread.h>
#include <stdatomic.h>
atomic_int v[1];
void *t0(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[0],1,memory_order_relaxed);
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_acq_rel);
  r=atomic_load_explicit(&v[0],memory_order_acquire);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  {e=0; r=atomic_compare_exchange_strong_explicit(&v[0],&e,2,memory_order_acq_rel,memory_order_acquire)?5:e;}
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_release);
  r=atomic_load_explicit(&v[0],memory_order_relaxed);
  {e=1; r=atomic_compare_exchange_strong_explicit(&v[0],&e,1,memory_order_acquire,memory_order_acquire)?5:e;}
  r=atomic_load_explicit(&v[0],memory_order_acquire);
  r=atomic_load_explicit(&v[0],memory_order_acquire);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  return 0;}
