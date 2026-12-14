#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>
atomic_int x;
static void *t(void *a);
static void race(void) {
	pthread_t a, b;
	pthread_create(&a, 0, t, 0); pthread_create(&b, 0, t, 0);
	(void)atomic_load_explicit(&x, memory_order_relaxed);
	pthread_join(a, 0); pthread_join(b, 0);
}
