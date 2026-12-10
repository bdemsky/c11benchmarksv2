#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
atomic_int x;
void *f(void *a) { atomic_fetch_add(&x, 1); return 0; }
int main(void) { pthread_t t; pthread_create(&t, 0, f, 0); atomic_fetch_add(&x, 1); pthread_join(t, 0); printf("x=%d\n", atomic_load(&x)); return 0; }
