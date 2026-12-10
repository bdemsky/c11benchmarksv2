#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
atomic_int x;
void *a2(void *a){ atomic_int *p=malloc(sizeof(*p)); atomic_init(p,7); return (void*)(long)atomic_load(p);}
void *b2(void *a){ atomic_int *p=malloc(sizeof(*p)); atomic_init(p,5); int v=atomic_load(p); atomic_store(&x,v); return 0;}
void *ta(void *a){ pthread_t t; int r=atomic_load(&x); pthread_create(&t,0,a2,0); pthread_join(t,0); return 0;}
void *tb(void *a){ pthread_t t; pthread_create(&t,0,b2,0); pthread_join(t,0); return 0;}
int main(){ pthread_t t,u; pthread_create(&t,0,ta,0); pthread_create(&u,0,tb,0); pthread_join(t,0); pthread_join(u,0); return 0;}
