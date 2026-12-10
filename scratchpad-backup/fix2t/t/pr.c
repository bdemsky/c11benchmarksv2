#include <pthread.h>
#include <stdio.h>
#include <stdatomic.h>
atomic_int x;
void *w(void *a){ atomic_store(&x, 1); return 0; }
int main(){ pthread_t t; pthread_create(&t,0,w,0); int r = atomic_load(&x); pthread_join(t,0); dprintf(2, "OUT r=%d\n", r); return 0; }
