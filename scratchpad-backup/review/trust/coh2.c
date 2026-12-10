#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int v;
void *t0(void *a){ int r;
  atomic_store_explicit(&v,2,memory_order_relaxed);
  r=atomic_load_explicit(&v,memory_order_relaxed);
  assert(r==2);
  return 0;}
void *t1(void *a){ int e=0;
  atomic_compare_exchange_strong_explicit(&v,&e,3,memory_order_relaxed,memory_order_relaxed);
  return 0;}
int main(){ pthread_t t[2];
  atomic_store(&v,0);
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_join(t[0],0); pthread_join(t[1],0);
  return 0;}
