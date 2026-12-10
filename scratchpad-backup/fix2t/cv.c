// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x20 => Number of buggy executions: 0
// Polling loops around timed waits whose exit condition is a flag set by
// another thread, which never signals.  In -g the wait that repeated the
// previous timeout blocked, and the deadlock check looked only at that
// wait's own reads (all current), not at the loop's stale read of the flag
// or the mutex relock: a false deadlock was reported in the first
// execution (review round 2, finding 1).  Condition variables here;
// timeout-loop-stop-flag.c has the other timed waits.  The check now covers the whole
// retry loop since its first timeout.
#include <pthread.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <time.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER, m2 = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER, c2 = PTHREAD_COND_INITIALIZER;
sem_t s;
atomic_uint fw;
atomic_int stop;
int ready;
static struct timespec later(void) {
	struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts); ts.tv_sec += 1; return ts; }
/* plain flag read under the mutex: only the relock tells it is stale */
void *cw(void *a){ struct timespec ts = later();
	pthread_mutex_lock(&m); while (!ready) pthread_cond_timedwait(&c, &m, &ts);
	pthread_mutex_unlock(&m); return 0; }
void *cw2(void *a){ struct timespec ts = later();
	pthread_mutex_lock(&m2); while (!atomic_load(&stop)) pthread_cond_timedwait(&c2, &m2, &ts);
	pthread_mutex_unlock(&m2); return 0; }
void *sw(void *a){ struct timespec ts = later();
	while (!atomic_load(&stop)) sem_timedwait(&s, &ts); return 0; }
void *fwt(void *a){ struct timespec ts = { 0, 1000000 };
	while (!atomic_load(&stop)) syscall(SYS_futex, &fw, FUTEX_WAIT_PRIVATE, 0, &ts, 0, 0);
	return 0; }
void *lw(void *a){ struct timespec ts = later();
	while (!atomic_load(&stop)) { if (pthread_mutex_timedlock(&m2, &ts) == 0) { pthread_mutex_unlock(&m2); break; } }
	return 0; }
int main(){ pthread_t t[2]; sem_init(&s, 0, 0);
	pthread_create(&t[0], 0, cw, 0);
	pthread_create(&t[1], 0, cw2, 0);
	pthread_mutex_lock(&m); ready = 1; pthread_mutex_unlock(&m);
	atomic_store(&stop, 1);
	for (int i = 0; i < 2; i++) pthread_join(t[i], 0);
	return 0; }
