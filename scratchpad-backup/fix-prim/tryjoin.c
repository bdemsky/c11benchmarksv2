#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
#include <stdio.h>
#include <assert.h>
atomic_int x, y;
void *t(void *a){ atomic_store(&x,1); return 0; }
void *u(void *a){ atomic_store(&y,1); return 0; }
int main(){ pthread_t a, b; pthread_create(&a,0,t,0); pthread_create(&b,0,u,0);
 int v = atomic_load(&x);
 int r = pthread_tryjoin_np(a, 0);
 printf("v=%d r=%d\n", v, r);
 if (r != 0) pthread_join(a,0);
 pthread_join(b,0);
 return 0; }
