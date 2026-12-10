// CAS spinlock; release by atomic store (REL=0), plain store (REL=1); protected data is atomic (relaxed) so we test the model's values
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
#include <sched.h>
atomic_int lk;
atomic_int data;
#define N 3
#define K 4
void *t(void *a){
  for(int i=0;i<K;i++){
    int e;
    for(;;){ e=0; if (atomic_compare_exchange_strong_explicit(&lk,&e,1,memory_order_acquire,memory_order_relaxed)) break; sched_yield(); }
    int d = atomic_load_explicit(&data,memory_order_relaxed);
    atomic_store_explicit(&data,d+1,memory_order_relaxed);
#if REL==0
    atomic_store_explicit(&lk,0,memory_order_release);
#elif REL==1
    *(int*)&lk = 0;
#elif REL==2
    atomic_fetch_sub_explicit(&lk,1,memory_order_release);
#elif REL==3
    atomic_exchange_explicit(&lk,0,memory_order_release);
#endif
  }
  return 0; }
int main(){ pthread_t th[N];
#ifdef PLAININIT
  *(int*)&lk = 0; *(int*)&data = 0;
#endif
  for(int i=0;i<N;i++) pthread_create(&th[i],0,t,0);
  for(int i=0;i<N;i++) pthread_join(th[i],0);
  assert(atomic_load(&data)==N*K);
  return 0; }
