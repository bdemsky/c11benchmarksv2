#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
atomic_int x;
void *t1(void *a){ int r=atomic_load(&x); atomic_int *p=malloc(sizeof(atomic_int)); atomic_init(p,r); return (void*)(long)atomic_load(p);}
void *t2(void *a){ atomic_int *p=malloc(sizeof(atomic_int)); atomic_init(p,5); int v=atomic_load(p); atomic_store(&x,v); return 0;}
int main(){ pthread_t t,u; pthread_create(&t,0,t1,0); pthread_create(&u,0,t2,0); pthread_join(t,0); pthread_join(u,0); return 0;}
