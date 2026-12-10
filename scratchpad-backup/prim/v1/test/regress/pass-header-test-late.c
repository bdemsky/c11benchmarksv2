/* Like pass-header-test.c, with a writer that writes x only after this
 * thread's go: the loop must run until it reads 5 and then store out.
 * The block before the header's test lost the executions that reach the
 * store; -g now finds the assertion (GenMC misses it). */
// EXPECT: -g => Program has hit assertion
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, go, out;
static void *t(void *arg) {
	int r = atomic_load(&x);
	atomic_store(&go, 1);
	while (r != 5)
		r = atomic_load(&x);
	atomic_store(&out, 1);
	return 0; }
static void *w(void *arg) {
	while (!atomic_load(&go)) ;
	atomic_store(&x, 5);
	return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, w, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	assert(atomic_load(&out) == 0);   /* fails in every real run */
	return 0; }
