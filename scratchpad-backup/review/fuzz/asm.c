#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
void __VERIFIER_assume(int);
atomic_int x;
void *t(void *a){ atomic_store(&x,1); return 0; }
void *t2(void *a){ int v = atomic_load(&x); __VERIFIER_assume(v==1); atomic_store(&x,2); return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t2,0); pthread_join(a,0); pthread_join(b,0); return 0; }
