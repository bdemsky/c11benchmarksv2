// EXPECT: -g => TruSt: complete executions: 2$
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: pruned \(inconsistent\) executions: 0
// EXPECT: -x20 => Number of buggy executions: 0
// In -g the program's clocks were the real ones, so a program whose
// atomic accesses depend on the time (here: on the time's low bits, as a
// timeout check would) did not replay its recorded executions: "replay
// mismatch" and pruned executions (review round 2, finding 9).  The clocks
// are now virtual in -g: a function of the execution graph, the same in
// every replay, increasing along happens-before.
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <time.h>
#include <sys/time.h>
atomic_int x, y;
atomic_long stamp;
static long now_ns(void) { struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec * 1000000000L + ts.tv_nsec; }
void *t(void *a){
	atomic_store(&stamp, now_ns());
	atomic_store(&x, 1);
	return 0; }
int main(){ pthread_t p; pthread_create(&p, 0, t, 0);
	long t0 = now_ns();
	if ((t0 / 1000) & 1)	/* depends on the clock */
		atomic_load(&y);
	if (atomic_load(&x)) {
		long s = atomic_load(&stamp);
		assert(now_ns() > s);	/* time grows along happens-before */
	}
	long t1 = now_ns();
	assert(t1 > t0);
	struct timeval tv; gettimeofday(&tv, 0);
	assert(time(0) == tv.tv_sec || time(0) == tv.tv_sec + 1);
	pthread_join(p, 0); return 0; }
