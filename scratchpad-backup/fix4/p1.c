// main plain-initialises an array of atomics, then workers touch each for the first time
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#ifndef N
#define N 20000
#endif
atomic_int arr[N];
atomic_int go;
void *t(void *a){
  long id=(long)a;
  for(int i=id;i<N;i+=2) atomic_fetch_add_explicit(&arr[i],1,memory_order_relaxed);
  return 0; }
int main(){ pthread_t a,b;
  atomic_store(&go,1);
  for(int i=0;i<N;i++) *(int*)&arr[i] = 7;   // plain init at main's clock c
  pthread_create(&a,0,t,(void*)0); pthread_create(&b,0,t,(void*)1);
  pthread_join(a,0); pthread_join(b,0); return 0; }
