#include <pthread.h>
#include <stdatomic.h>
atomic_int v[3];
void *t0(void *a){ int r=0,e; (void)e;
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  r=atomic_fetch_add_explicit(&v[1],1,memory_order_acq_rel);
  {e=0; r=atomic_compare_exchange_strong_explicit(&v[2],&e,2,memory_order_release,memory_order_relaxed)?5:e;}
  if (r==1) r=atomic_exchange_explicit(&v[2],1,memory_order_seq_cst);
  atomic_store_explicit(&v[0],1,memory_order_seq_cst);
  {e=2; r=atomic_compare_exchange_strong_explicit(&v[1],&e,1,memory_order_relaxed,memory_order_relaxed)?5:e;}
  r=atomic_load_explicit(&v[2],memory_order_acquire);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  r=atomic_exchange_explicit(&v[1],2,memory_order_seq_cst);
  if (r==2) r=atomic_load_explicit(&v[1],memory_order_acquire);
  r=atomic_load_explicit(&v[0],memory_order_acquire);
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_acq_rel);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  int q=atomic_load(&v[0]); (void)q;
  return 0;}
