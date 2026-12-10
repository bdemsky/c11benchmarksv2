#include <pthread.h>
#include <stdatomic.h>
atomic_int v[1];
void *t0(void *a){ int r=0,e; (void)e;
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  {e=2; r=atomic_compare_exchange_strong_explicit(&v[0],&e,1,memory_order_release,memory_order_relaxed)?5:e;}
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_release);
  atomic_store_explicit(&v[0],1,memory_order_seq_cst);
  if (r==2) r=atomic_load_explicit(&v[0],memory_order_acquire);
  if (r==1) atomic_store_explicit(&v[0],1,memory_order_seq_cst);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  if (r==2) r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  if (r==2) {e=1; r=atomic_compare_exchange_strong_explicit(&v[0],&e,3,memory_order_acq_rel,memory_order_acquire)?5:e;}
  {e=0; r=atomic_compare_exchange_strong_explicit(&v[0],&e,2,memory_order_release,memory_order_relaxed)?5:e;}
  atomic_store_explicit(&v[0],1,memory_order_seq_cst);
  r=atomic_load_explicit(&v[0],memory_order_relaxed);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  return 0;}
