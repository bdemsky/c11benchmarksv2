#include <pthread.h>
#include <stdatomic.h>
atomic_int v[1];
void *t0(void *a){ int r=0,e; (void)e;
  if (r==2) atomic_store_explicit(&v[0],1,memory_order_seq_cst);
  r=atomic_exchange_explicit(&v[0],1,memory_order_seq_cst);
  r=atomic_exchange_explicit(&v[0],1,memory_order_seq_cst);
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  if (r==2) r=atomic_exchange_explicit(&v[0],1,memory_order_seq_cst);
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_seq_cst);
  if (r==0) r=atomic_fetch_add_explicit(&v[0],1,memory_order_seq_cst);
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  return 0;}
int main(){ pthread_t t[2];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  return 0;}
