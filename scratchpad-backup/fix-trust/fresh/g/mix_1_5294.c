#include <pthread.h>
#include <stdatomic.h>
atomic_int v[3];
void *t0(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[1],2,memory_order_relaxed);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  if (r==0) r=atomic_exchange_explicit(&v[2],2,memory_order_release);
  r=atomic_exchange_explicit(&v[1],1,memory_order_acq_rel);
  r=atomic_exchange_explicit(&v[1],2,memory_order_relaxed);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  return 0;}
