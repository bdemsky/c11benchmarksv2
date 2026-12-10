#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
atomic_int x;
void *t(void *a){ atomic_store(&x,1); pthread_exit((void*)7); }
int main(){ pthread_t a; void *r; pthread_create(&a,0,t,0); pthread_join(a,&r); printf("r=%ld x=%d\n",(long)r, atomic_load(&x)); return 0; }
