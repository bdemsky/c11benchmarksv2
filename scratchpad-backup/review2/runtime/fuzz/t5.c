// thread stack / TLS reuse: sequential threads with atomics on stack and in TLS; plus heap reuse
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
static _Thread_local atomic_int tl;
atomic_int *shared;
void *helper(void *a){ atomic_int *p=a; atomic_fetch_add_explicit(p,1,memory_order_relaxed); return 0; }
void *t(void *a){
  long id=(long)a;
  atomic_int loc;                       // same stack slot as the previous thread
  int e;
  assert(atomic_load_explicit(&tl,memory_order_relaxed)==0);
  atomic_store_explicit(&tl,id,memory_order_relaxed);
  atomic_init(&loc, 100*id);
  pthread_t h; pthread_create(&h,0,helper,&loc); 
  atomic_fetch_add_explicit(&loc,1,memory_order_relaxed);
  pthread_join(h,0);
  assert(atomic_load_explicit(&loc,memory_order_relaxed)==100*id+2);
  assert(atomic_load_explicit(&tl,memory_order_relaxed)==id);
  atomic_int *hp = malloc(sizeof *hp);
  *(int*)hp = id;                         // plain init
  e = id;
  assert(atomic_compare_exchange_strong_explicit(hp,&e,id+1,memory_order_relaxed,memory_order_relaxed));
  assert(atomic_load_explicit(hp,memory_order_relaxed)==id+1);
  free(hp);
  return 0; }
int main(){
  for(long i=1;i<=NT;i++){ pthread_t a,b; pthread_create(&a,0,t,(void*)i); pthread_create(&b,0,t,(void*)(i+50)); pthread_join(a,0); pthread_join(b,0);}
  return 0; }
