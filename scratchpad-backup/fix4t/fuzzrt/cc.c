// EXPECT: -x 20 => Number of buggy executions: 0
// pthread_cond_timedwait on a condition variable whose condattr chose
// CLOCK_MONOTONIC (review round 3, finding 15): the deadline was read as
// CLOCK_REALTIME, decades in the past, so the wait timed out at once.
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c; int ready;
void *thr(void *a){ usleep(10000); pthread_mutex_lock(&m); ready=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_condattr_t at; pthread_condattr_init(&at); pthread_condattr_setclock(&at, CLOCK_MONOTONIC);
	pthread_cond_init(&c, &at);
	pthread_create(&t,0,thr,0);
	struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts); ts.tv_sec += 5;
	pthread_mutex_lock(&m); int r = 0;
	while (!ready && r == 0) r = pthread_cond_timedwait(&c,&m,&ts);
	pthread_mutex_unlock(&m);
	if (r) { fprintf(stderr,"BUG: timed out (rc=%d)\n", r); abort(); }
	pthread_join(t,0); return 0; }
