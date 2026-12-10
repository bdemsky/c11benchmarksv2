#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <stdio.h>
atomic_int x;
int plain;
void *t(void *a){ atomic_store(&x,1); plain = 1; return 0; }
void *t2(void *a){ atomic_load(&x); plain = 2; return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t2,0); pthread_exit(0); }
