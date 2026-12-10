// EXPECT: -x3 => Number of buggy executions: 3
// EXPECT: -x3 => Livelock
// TIMEOUT: 60
// A test-and-set spin on a lock nobody releases: every iteration is an
// exchange (a write), so the lone-spinner check saw progress and the run
// spun until memory ran out.  An RMW that writes back the value it read is
// not progress.
#include <pthread.h>
#include <stdatomic.h>
atomic_int lk;
void *thr(void *a) { return 0; }
int main() { pthread_t t; pthread_create(&t, 0, thr, 0); pthread_join(t, 0);
	atomic_exchange(&lk, 1);
	while (atomic_exchange(&lk, 1))
		;
	return 0; }
