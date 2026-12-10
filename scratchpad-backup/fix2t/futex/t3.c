// tryjoin polling loop with other work flag
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
atomic_int go, stop;
void *t(void *a){ while(!atomic_load(&go)); return 0; }
void *k(void *a){ atomic_store(&stop,1); return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,k,0);
  while (pthread_tryjoin_np(a,0)==EBUSY) { if (atomic_load(&stop)) { atomic_store(&go,1); pthread_join(a,0); break; } }
  pthread_join(b,0); return 0; }
