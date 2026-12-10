/* -m with a small -f while main is blocked in join (review round 3,
 * finding 29; fuzzrt/m1.c): main holds the minimal clock vector back, so
 * without -r a collection frees nothing but still walks the whole trace,
 * at every step with -f 1: quadratic.  A collection that frees nothing
 * now doubles the wait before the next one. */
// TIMEOUT: 20
// EXPECT: -x1 -m 1 -f 1 => Number of buggy executions: 0
// EXPECT: -x2 -m 100 -f 10 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#define ITER 100000
atomic_long ctr;
static void *w(void *a) {
	for (int i = 0; i < ITER; i++)
		atomic_fetch_add(&ctr, 1);
	return 0;
}
int main() {
	pthread_t t[2];
	for (int i = 0; i < 2; i++)
		pthread_create(&t[i], 0, w, 0);
	for (int i = 0; i < 2; i++)
		pthread_join(t[i], 0);
	assert(atomic_load(&ctr) == 2 * ITER);
	return 0;
}
