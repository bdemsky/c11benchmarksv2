// EXPECT: -g => TruSt: complete executions: 2$
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -x10 => Total executions: 10
// pthread_timedjoin_np / pthread_clockjoin_np never timed out, in either
// mode: they waited as pthread_join does, so a join with a grace period
// (here: a thread that only finishes once asked to) deadlocked (review
// round 2, finding 3).  -g now explores both answers (the thread finished
// or not), fuzzing times out on the real clock.
#define _GNU_SOURCE
#include <pthread.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <errno.h>
#include <time.h>
#include <assert.h>
sem_t s;
atomic_int x;
void *waiter(void *a){ sem_wait(&s); return 0; }
void *quick(void *a){ atomic_store(&x, 1); return 0; }
static struct timespec soon(clockid_t clk) {
	struct timespec ts; clock_gettime(clk, &ts);
	ts.tv_nsec += 1000000; if (ts.tv_nsec >= 1000000000) { ts.tv_nsec -= 1000000000; ts.tv_sec++; }
	return ts; }
int main(){ pthread_t a, b; sem_init(&s, 0, 0);
	pthread_create(&a, 0, waiter, 0);
	struct timespec ts = soon(CLOCK_REALTIME);
	int r = pthread_timedjoin_np(a, 0, &ts);
	assert(r == ETIMEDOUT);	/* a waits for the post below */
	sem_post(&s); pthread_join(a, 0);
	pthread_create(&b, 0, quick, 0);
	ts = soon(CLOCK_MONOTONIC);
	r = pthread_clockjoin_np(b, 0, CLOCK_MONOTONIC, &ts);
	if (r == 0)
		assert(atomic_load(&x) == 1);
	else
		pthread_join(b, 0);
	return 0; }
