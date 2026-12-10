#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
atomic_int x; atomic_int *volatile bad = (atomic_int*)8;
void *t(void *a){ atomic_store(&x,1); return 0; }
void *t2(void *a){ if (atomic_load(&x)==1) {
#ifdef EXITT
  exit(0);
#else
  atomic_store(bad, 1);
#endif
 } return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t2,0); pthread_join(a,0); pthread_join(b,0); printf("main done\n"); return 0; }
