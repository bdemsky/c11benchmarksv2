// classic benchmark: workers run until main, after sleeping, sets stop
#include <pthread.h>
#include <stdio.h>
#include <unistd.h>
#include <stdatomic.h>
atomic_int stop; atomic_long ctr;
void *w(void *a){ while(!atomic_load(&stop)) atomic_fetch_add(&ctr,1); return 0; }
int main(){ pthread_t t[2]; for(int i=0;i<2;i++) pthread_create(&t[i],0,w,0);
  usleep(MS*1000); atomic_store(&stop,1);
  for(int i=0;i<2;i++) pthread_join(t[i],0); fprintf(stderr,"ctr=%ld\n", atomic_load(&ctr)); return 0; }
