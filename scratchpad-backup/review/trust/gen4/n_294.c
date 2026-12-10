#include <pthread.h>
#include <stdatomic.h>
atomic_int v[1];
void *t0(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  {e=1; r=atomic_compare_exchange_strong_explicit(&v[0],&e,2,memory_order_seq_cst,memory_order_seq_cst)?5:e;}
  if (r==0) atomic_store_explicit(&v[0],2,memory_order_release);
  return 0;}
void *t1(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  atomic_store_explicit(&v[0],2,memory_order_release);
  atomic_store_explicit(&v[0],1,memory_order_release);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  return 0;}
