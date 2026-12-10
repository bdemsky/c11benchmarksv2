/* `for (;;) { inc; v = load; dec; if (v) break; }` entered right after
 * another fetch_add of the counter.  The FAI ZNE "rotated" shape matched
 * it with the wait at the header's top, before the iteration's reads, and
 * the thread blocked although its read would leave the loop: -g gave 0
 * complete, 1 blocked and missed the assertion.  The rotated shape is
 * gone, and dec must not be followed by a loop exit before the header
 * (GenMC's post-dominance check misses the exit in the header itself, and
 * misses this assertion too). */
// EXPECT: -g => Program has hit assertion
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, y, out;
static void *t(void *arg) {
	atomic_fetch_add(&x, 2);          /* e.g. register */
	for (;;) {
		atomic_fetch_add(&x, 1);
		int v = atomic_load(&y);
		atomic_fetch_sub(&x, 1);
		if (v) break;
	}
	atomic_store(&out, 1);
	return 0; }
int main(void) { pthread_t p; atomic_store(&y, 1); pthread_create(&p, 0, t, 0);
	pthread_join(p, 0);
	assert(atomic_load(&out) == 0);  /* fails in every real run */
	return 0; }
