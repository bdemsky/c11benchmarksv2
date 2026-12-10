#include <pthread.h>
#include <assert.h>
#include <stdatomic.h>
#include <stdlib.h>
atomic_int x;
int *bad;
void *f(void *p) { atomic_store_explicit(&x, 1, memory_order_relaxed); return 0; }
int main(int argc, char **argv) {
	pthread_t t;
	bad = (int *)(long)atoi("16");
	pthread_create(&t, 0, f, 0);
	int v = atomic_load_explicit(&x, memory_order_relaxed);
	if (v) {
		if (argc > 1) assert(!v);
		else *bad = 1;
	}
	pthread_join(t, 0);
	return 0;
}
