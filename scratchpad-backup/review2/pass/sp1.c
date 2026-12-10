/* samePtr: two distinct stack atomics are "identical" allocas.
 * fetch_add(&a) / fetch_sub(&b) is then taken for a zero-net-effect pair. */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int stop; atomic_int *pa, *pb;
static void *obs(void *arg) { atomic_store(&stop, 1); return 0; }
int main(void) {
	atomic_int a, b; pthread_t p;
	atomic_init(&a, 0); atomic_init(&b, 0);
	pa = &a; pb = &b;
	pthread_create(&p, 0, obs, 0);
	for (;;) {
		atomic_fetch_add(&a, 1);
		int v = atomic_load(&stop);
		atomic_fetch_sub(&b, 1);
		if (v) break;
	}
	pthread_join(p, 0);
	assert(atomic_load(&a) < 2);   /* fails when the loop runs twice */
	return 0; }
