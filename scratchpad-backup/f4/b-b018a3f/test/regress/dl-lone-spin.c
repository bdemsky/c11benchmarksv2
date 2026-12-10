// EXPECT: -x2 => Deadlock detected \(livelock
// EXPECT: -g => Deadlock detected
// TIMEOUT: 60
// A spin loop that no other thread can end.  In fuzzing mode it spun
// silently until memory ran out (each iteration adds actions); many
// iterations in a row with no write while no other thread can run are now
// reported (a fuzzing read may return an older write, so one is not
// enough).  The same for a sched_yield loop.
#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
atomic_int f;
void *t(void *a) { return 0; }
int main() {
	pthread_t a;
	pthread_create(&a, 0, t, 0);
	pthread_join(a, 0);
	while (!atomic_load(&f))
		;
	while (!atomic_load(&f))
		sched_yield();
	return 0;
}
