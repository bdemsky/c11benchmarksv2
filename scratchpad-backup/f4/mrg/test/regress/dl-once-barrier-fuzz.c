// EXPECT: -x50 => Deadlock detected
// EXPECT: -g => Deadlock detected
// TIMEOUT: 60
// A barrier for three that only two threads reach.  In fuzzing mode the
// waiters yielded and retried forever; they now wait on the barrier word
// and the deadlock is reported (pthread_once waits the same way).
#include <pthread.h>
pthread_barrier_t bar;
pthread_once_t once = PTHREAD_ONCE_INIT;
static void init(void) {}
void *t(void *x) { pthread_once(&once, init); pthread_barrier_wait(&bar); return 0; }
int main() {
	pthread_t a;
	pthread_barrier_init(&bar, 0, 3);
	pthread_create(&a, 0, t, 0);
	pthread_once(&once, init);
	pthread_barrier_wait(&bar);
	pthread_join(a, 0);
	return 0;
}
