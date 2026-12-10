#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdatomic.h>
atomic_int garr[N];
void *volatile sink;
void *thr(void *a){ return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
#if MODE==0
  for (int j=0;j<N;j++) atomic_store_explicit(&garr[j],j,memory_order_relaxed);
#elif MODE==1
  for (int j=0;j<N;j++) atomic_store(&garr[0],j);          // one location
#elif MODE==2
  for (int j=0;j<N;j++) atomic_init(&garr[j],j);  for (int j=0;j<N;j++) atomic_load(&garr[j]);
#elif MODE==3
  for (int j=0;j<N;j++) atomic_load(&garr[j]);
#endif
  return 0; }
