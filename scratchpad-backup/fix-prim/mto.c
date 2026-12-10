// EXPECT: -x20 => Number of buggy executions: 0
// EXPECT: -x20 => Total executions: 20
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// An ERRORCHECK mutex: relocking fails with EDEADLK (it used to block)
// and unlocking a mutex the thread does not hold fails with EPERM.
// pthread_mutex_timedlock/clocklock used to be plain locks that never time
// out; with a deadline in the past on a held mutex they now may.
#include <pthread.h>
#include <assert.h>
#include <errno.h>
#include <time.h>
pthread_mutex_t e, h = PTHREAD_MUTEX_INITIALIZER;
int timedout;
void *t(void *a){
	assert(pthread_mutex_unlock(&e) == EPERM);	/* main holds it */
	struct timespec past; clock_gettime(CLOCK_REALTIME, &past); past.tv_sec -= 1;
	int r = pthread_mutex_timedlock(&h, &past);
	assert(r == 0 || r == ETIMEDOUT);
	if (r == 0) pthread_mutex_unlock(&h); else timedout = 1;
	clock_gettime(CLOCK_MONOTONIC, &past); past.tv_sec -= 1;
	r = pthread_mutex_clocklock(&h, CLOCK_MONOTONIC, &past);
	assert(r == 0 || r == ETIMEDOUT);
	if (r == 0) pthread_mutex_unlock(&h);
	return 0; }
int main(){ pthread_mutexattr_t at; pthread_mutexattr_init(&at);
	pthread_mutexattr_settype(&at, PTHREAD_MUTEX_ERRORCHECK);
	pthread_mutex_init(&e,&at);
	assert(pthread_mutex_unlock(&e) == EPERM);	/* not locked */
	pthread_mutex_lock(&e);
	assert(pthread_mutex_lock(&e) == EDEADLK);
	pthread_t a;
	pthread_mutex_lock(&h);
	pthread_create(&a,0,t,0);
	pthread_mutex_unlock(&h);
	pthread_join(a,0); assert(!timedout);
	assert(pthread_mutex_unlock(&e) == 0);
	return 0; }
