// invariants that hold in C11: RMW uniqueness, coherence, with stores mixed in
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
#define N 3
#define K 6
atomic_int x;           // only fetch_add
atomic_int y;           // CAS increments + main's plain init
int seen[N*K+1];
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *t(void *a){
  int last = -1, lasty = -1;
  for(int i=0;i<K;i++){
    int v = atomic_fetch_add_explicit(&x,1,memory_order_relaxed);
    assert(v > last); last = v;
    int r = atomic_load_explicit(&x,memory_order_relaxed);
    assert(r >= v+1); last = r-1 > last ? r-1 : last;
    // CAS increment of y
    int e = atomic_load_explicit(&y,memory_order_relaxed);
    assert(e >= lasty);
    while(!atomic_compare_exchange_weak_explicit(&y,&e,e+1,memory_order_relaxed,memory_order_relaxed)) { assert(e >= lasty); }
    lasty = e+1;
    assert(atomic_load_explicit(&y,memory_order_relaxed) >= lasty);
    pthread_mutex_lock(&m); assert(v>=0 && v < N*K && !seen[v]); seen[v]=1; pthread_mutex_unlock(&m);
  }
  return 0; }
int main(){ pthread_t th[N];
  *(int*)&y = 0;
  for(int i=0;i<N;i++) pthread_create(&th[i],0,t,0);
  for(int i=0;i<N;i++) pthread_join(th[i],0);
  assert(atomic_load(&x)==N*K);
  assert(atomic_load(&y)==N*K);
  return 0; }
