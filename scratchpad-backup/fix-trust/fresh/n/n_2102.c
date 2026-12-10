#include <pthread.h>
#include <stdatomic.h>
atomic_int v[2];
void *c1(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  r=atomic_load_explicit(&v[0],memory_order_acquire);
  if (r==0) r=atomic_load_explicit(&v[1],memory_order_acquire);
  return 0;}
void *c0(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  if (r==0) {e=0; r=atomic_compare_exchange_strong_explicit(&v[1],&e,1,memory_order_seq_cst,memory_order_seq_cst)?5:e;}
  pthread_create(&k,0,c1,0);
  return 0;}
void *c3(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  if (r==2) atomic_store_explicit(&v[1],2,memory_order_seq_cst);
  return 0;}
void *c2(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  pthread_create(&k,0,c3,0);
  pthread_join(k,0);
  if (r==0) r=atomic_load_explicit(&v[0],memory_order_seq_cst);
  return 0;}
void *t0(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  pthread_create(&k,0,c0,0);
  pthread_create(&k,0,c2,0);
  pthread_join(k,0);
  atomic_store_explicit(&v[0],2,memory_order_seq_cst);
  return 0;}
void *t1(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_acq_rel);
  atomic_store_explicit(&v[0],1,memory_order_seq_cst);
  atomic_store_explicit(&v[1],2,memory_order_relaxed);
  return 0;}
void *c4(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  {e=2; r=atomic_compare_exchange_strong_explicit(&v[0],&e,2,memory_order_relaxed,memory_order_relaxed)?5:e;}
  return 0;}
void *t2(void *a){ int r=0,e; pthread_t k; int hk=0; (void)e;
  atomic_store_explicit(&v[1],1,memory_order_release);
  pthread_create(&k,0,c4,0);
  pthread_join(k,0);
  if (r==1) {e=2; r=atomic_compare_exchange_strong_explicit(&v[0],&e,3,memory_order_seq_cst,memory_order_seq_cst)?5:e;}
  return 0;}
int main(){ pthread_t t[3];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_create(&t[2],0,t2,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  pthread_join(t[2],0);
  return 0;}
