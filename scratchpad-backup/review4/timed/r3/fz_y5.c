// spin with a local bound: for(i<N) if (flag) break;  others blocked
#include <pthread.h>
#include <stdio.h>
#include <stdatomic.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
atomic_int flag;
void *thr(void *a){ pthread_mutex_lock(&m); atomic_store(&flag,1); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_mutex_lock(&m); pthread_create(&t,0,thr,0);
  int i; for (i=0;i<50000;i++) if (atomic_load(&flag)) break;   // bounded spin then give up
  pthread_mutex_unlock(&m);
  pthread_join(t,0); printf("done %d\n", i); return 0; }
