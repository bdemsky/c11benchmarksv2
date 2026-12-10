#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
#include <stdio.h>
atomic_int a, b, c;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
int *volatile nullp;
static void bug(int v) {
#if MODE == 0
	assert(v);
#elif MODE == 1
	if (!v) *nullp = 1;
#else
	if (!v) abort();
#endif
}
static void *X(void *arg) {
#ifdef LOCK
	pthread_mutex_lock(&m);
#endif
	int r = atomic_load_explicit(&a, memory_order_relaxed);
	bug(r == 1);
#ifdef LOCK
	pthread_mutex_unlock(&m);
#endif
	atomic_store_explicit(&c, 1, memory_order_relaxed);
	return 0;
}
static void *Y(void *arg) {
	atomic_store_explicit(&a, 1, memory_order_relaxed);
	atomic_store_explicit(&b, 1, memory_order_relaxed);
#ifdef LOCK
	pthread_mutex_lock(&m);
	pthread_mutex_unlock(&m);
#endif
	return 0;
}
int main() {
	pthread_t x, y;
	pthread_create(&x, 0, X, 0);
	pthread_create(&y, 0, Y, 0);
	int r = atomic_load_explicit(&b, memory_order_relaxed);
	bug(r == 1);
	(void)atomic_load_explicit(&c, memory_order_relaxed);
	pthread_join(x, 0);
	pthread_join(y, 0);
	return 0;
}
