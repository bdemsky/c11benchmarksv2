#include <pthread.h>
#include <stdio.h>
#include <stdatomic.h>
atomic_long ctr;
void *w(void *a){ for (int i=0;i<ITER;i++) atomic_fetch_add(&ctr,1); return 0; }
int main(){ pthread_t t[2]; for(int i=0;i<2;i++) pthread_create(&t[i],0,w,0);
  for(int i=0;i<2;i++) pthread_join(t[i],0); return 0; }
