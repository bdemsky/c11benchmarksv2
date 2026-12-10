// two lazily-converted plain stores with the same thread clock
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
atomic_int x; atomic_int go, ack;
void *t(void *a){
  *(int*)&x = 1;            // plain store
  atomic_store(&go, 1);
  return 0; }
void *t2(void *a){
  int s=0; for(int i=0;i<4;i++) s+=atomic_load_explicit(&x, memory_order_relaxed);
  return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t2,0); 
  *(int*)&x = 5; atomic_load(&x); *(int*)&x = 6; atomic_load(&x); *(int*)&x = 7; int v=atomic_load(&x);
  pthread_join(a,0); pthread_join(b,0); return 0; }
