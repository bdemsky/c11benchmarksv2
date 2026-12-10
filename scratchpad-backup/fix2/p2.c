// N fixed; F filler actions between the plain init and the first atomic touches
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#define N 5000
atomic_int arr[N];
atomic_int dummy;
void *t(void *a){
  long id=(long)a;
  for(int i=id;i<N;i+=2) atomic_fetch_add_explicit(&arr[i],1,memory_order_relaxed);
  return 0; }
int main(){ pthread_t a,b;
  atomic_store(&dummy,1);
#ifdef PLAIN
  for(int i=0;i<N;i++) *(int*)&arr[i] = 7;
#endif
  for(int i=0;i<F;i++) atomic_store_explicit(&dummy,i,memory_order_relaxed);
  pthread_create(&a,0,t,(void*)0); pthread_create(&b,0,t,(void*)1);
  pthread_join(a,0); pthread_join(b,0); return 0; }
