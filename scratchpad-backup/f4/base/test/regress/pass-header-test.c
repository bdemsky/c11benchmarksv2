/* A while loop whose first test uses a value loaded before the loop: the
 * header tests a phi of the body's load.  The spin-loop block on the
 * backedge came before the header tested the new value, so the thread
 * blocked after reading 5 and -g reported a false deadlock.  The backedge
 * now evaluates the header's test on the new value (as GenMC does) and
 * blocks only if the loop goes on.  -g: 2 complete (first read 5, or 0
 * then 5), 1 blocked; GenMC explores only the first of the two complete
 * executions. */
// EXPECT: -g -v1 => TruSt: complete executions: 2$
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
atomic_int x, seen;
static void *t(void *arg) {
	int r = atomic_load(&x);
	atomic_store(&seen, 1);
	while (r != 5)
		r = atomic_load(&x);
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&x, 5);
	pthread_join(p, 0);
	return 0; }
