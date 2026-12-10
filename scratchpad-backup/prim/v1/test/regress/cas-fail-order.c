// A failed compare-exchange is a load with the failure order.  t2's CAS
// (success acquire, failure relaxed) that fails by reading t1's release
// store must not synchronize with it, so t2 may then read data == 0.  The
// read used the success order, so the assertion never failed.
// EXPECT: -x3000 => Number of buggy executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 1
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int data, flag;
void *t1(void *a){ atomic_store_explicit(&data,1,memory_order_relaxed);
  atomic_store_explicit(&flag,1,memory_order_release); return 0;}
void *t2(void *a){ int e=0;
  if (!atomic_compare_exchange_strong_explicit(&flag,&e,2,memory_order_acquire,memory_order_relaxed)) {
    int d=atomic_load_explicit(&data,memory_order_relaxed);
    assert(d==1);
  }
  return 0;}
int main(){ pthread_t a,b; pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0);
  pthread_join(a,0); pthread_join(b,0); return 0;}
