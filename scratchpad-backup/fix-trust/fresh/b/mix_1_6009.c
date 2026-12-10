#include <pthread.h>
#include <stdatomic.h>
atomic_int v[2];
void *t0(void *a){ int r=0,e; (void)e;
  if (r==1) {e=1; r=atomic_compare_exchange_strong_explicit(&v[0],&e,2,memory_order_relaxed,memory_order_relaxed)?5:e;}
  return 0;}
void *t1(void *a){ int r=0,e; (void)e;
  r=atomic_exchange_explicit(&v[0],1,memory_order_seq_cst);
  atomic_store_explicit(&v[1],1,memory_order_release);
  r=atomic_fetch_add_explicit(&v[0],1,memory_order_release);
  {e=0; r=atomic_compare_exchange_strong_explicit(&v[0],&e,1,memory_order_acquire,memory_order_acquire)?5:e;}
  return 0;}
void *t2(void *a){ int r=0,e; (void)e;
  atomic_store_explicit(&v[0],2,memory_order_relaxed);
  if (r==0) atomic_store_explicit(&v[1],1,memory_order_release);
  return 0;}
void *t3(void *a){ int r=0,e; (void)e;
  {e=1; r=atomic_compare_exchange_strong_explicit(&v[0],&e,3,memory_order_acquire,memory_order_acquire)?5:e;}
  if (r==2) atomic_store_explicit(&v[0],1,memory_order_seq_cst);
  return 0;}
int main(){ pthread_t t[4];
  pthread_create(&t[0],0,t0,0);
  pthread_create(&t[1],0,t1,0);
  pthread_create(&t[2],0,t2,0);
  pthread_create(&t[3],0,t3,0);
  pthread_join(t[0],0);
  pthread_join(t[1],0);
  pthread_join(t[2],0);
  pthread_join(t[3],0);
  int q=atomic_load(&v[0]); (void)q;
  return 0;}
