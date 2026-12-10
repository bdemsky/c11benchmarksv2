#include <pthread.h>
#include <stdio.h>
#include <stdatomic.h>
atomic_long ctr[NT];
void *w(void *a){ long id=(long)a; for (int i=0;i<TOTAL/NT;i++) atomic_fetch_add(&ctr[id],1); return 0; }
int main(){ pthread_t t[NT]; for(long i=0;i<NT;i++) pthread_create(&t[i],0,w,(void*)i);
  for(int i=0;i<NT;i++) pthread_join(t[i],0); return 0; }
