#include <pthread.h>
#include <stdio.h>
#include <stdatomic.h>
atomic_int x;
void *f(void*a){atomic_fetch_add(&x,1);return 0;}
int main(){pthread_t t;pthread_create(&t,0,f,0);atomic_fetch_add(&x,1);pthread_join(t,0);printf("x=%d\n",x);return 0;}
