/* -G (explore past bugs) ended an execution at the assertion, as -g does
 * (review round 3, finding 32).  The other threads' later events were
 * then never added, nor the revisits they cause: here main reads b before
 * X writes it, fails, and the executions where main reads X's write (2:
 * c read as 0 or 1) were never explored.  GenMC, with the assertion made
 * an assume, counts 2.  The thread that hits a bug now stops (as a failed
 * assume) and the others run on.  Also through abort(). */
// EXPECT: -G => TruSt: complete executions: 2
// EXPECT: -G => TruSt: buggy executions: 1
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
atomic_int b, c;
static void *X(void *a) {
	atomic_store_explicit(&b, 1, memory_order_relaxed);
	atomic_store_explicit(&c, 1, memory_order_relaxed);
	return 0;
}
int main() {
	pthread_t u;
	pthread_create(&u, 0, X, 0);
	int r = atomic_load_explicit(&b, memory_order_relaxed);
#ifdef ABORT
	if (r != 1)
		abort();
#else
	assert(r == 1);
#endif
	(void)atomic_load_explicit(&c, memory_order_relaxed);
	pthread_join(u, 0);
	return 0;
}
