// bounded yield backoff after the only other thread finished
#include <pthread.h>
#include <stdio.h>
#include <sched.h>
void *thr(void *a){ return 0; }
int main(){ pthread_t t; int n=0; pthread_create(&t,0,thr,0); pthread_join(t,0);
  for (int i=0;i<30000;i++){ sched_yield(); n++; }
  printf("done %d\n",n); return 0; }
