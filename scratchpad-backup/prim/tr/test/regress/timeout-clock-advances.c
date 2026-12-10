// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x50 => Number of buggy executions: 0
// A timed wait that times out, or a sleep, lasts until its deadline on
// the program's clock, in both modes (fuzzing: the virtual clock jumps to
// the deadline; -g: the thread's clock moves past it).  -g still explores
// a timeout whenever the wait could time out at all (it makes no timing
// assumptions), but the time the thread then sees is consistent with it.
#include <pthread.h>
#include <semaphore.h>
#include <time.h>
#include <unistd.h>
#include <errno.h>
#include <assert.h>
pthread_mutex_t mu = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t cv = PTHREAD_COND_INITIALIZER;
sem_t s;
static long ms_since(const struct timespec *a) {
	struct timespec b; clock_gettime(CLOCK_MONOTONIC, &b);
	return (b.tv_sec - a->tv_sec) * 1000 + (b.tv_nsec - a->tv_nsec) / 1000000; }
static struct timespec in_ms(clockid_t clk, long ms) {
	struct timespec t; clock_gettime(clk, &t);
	t.tv_nsec += ms * 1000000; while (t.tv_nsec >= 1000000000) { t.tv_sec++; t.tv_nsec -= 1000000000; }
	return t; }
void *idle(void *a) { return 0; }
int main() {
	pthread_t t; pthread_create(&t, 0, idle, 0);
	sem_init(&s, 0, 0);
	struct timespec st; clock_gettime(CLOCK_MONOTONIC, &st);
	struct timespec dl = in_ms(CLOCK_REALTIME, 20);
	pthread_mutex_lock(&mu);
	int r = pthread_cond_timedwait(&cv, &mu, &dl);
	pthread_mutex_unlock(&mu);
	if (r == ETIMEDOUT) assert(ms_since(&st) >= 20);
	clock_gettime(CLOCK_MONOTONIC, &st);
	dl = in_ms(CLOCK_REALTIME, 30);
	if (sem_timedwait(&s, &dl) != 0) assert(ms_since(&st) >= 30);
	clock_gettime(CLOCK_MONOTONIC, &st);
	usleep(40000);
	assert(ms_since(&st) >= 40);
	pthread_join(t, 0);
	return 0; }
