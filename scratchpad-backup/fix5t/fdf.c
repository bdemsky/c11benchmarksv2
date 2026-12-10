// EXPECT: -x 5 => Number of buggy executions: 0
// EXPECT: -x 5 => Number of complete, bug-free executions: 5
// Deadlines and clocks (review round 3, finding 26).  A deadline with
// tv_sec near INT64_MAX ("forever") overflowed into the past, so the
// waits timed out at once; and C11's timespec_get read the real clock,
// which lags behind the virtual one once the program has slept, so a 5 s
// deadline from it had passed already.
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <stdint.h>
#include <unistd.h>
#include <semaphore.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER, m2 = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; int ready;
void *thr(void *a){ usleep(1000); pthread_mutex_lock(&m); ready = 1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m);
	sem_post(&s); usleep(1000); pthread_mutex_unlock(&m2); return 0; }
static void check(int r, const char *what){ if (r) { fprintf(stderr, "BUG: %s timed out\n", what); abort(); } }
int main(){ pthread_t t; sem_init(&s, 0, 0); pthread_mutex_lock(&m2);
	pthread_create(&t, 0, thr, 0);
	struct timespec ts = { INT64_MAX, 0 };
	pthread_mutex_lock(&m); int r = 0;
	while (!ready && r == 0) r = pthread_cond_timedwait(&c, &m, &ts);
	pthread_mutex_unlock(&m); check(r, "cond");
	check(sem_timedwait(&s, &ts), "sem");
	check(pthread_mutex_timedlock(&m2, &ts), "mutex");
	pthread_join(t, 0);
	sleep(30);	/* virtual time is now 30 s ahead of the real clock */
	ready = 0; pthread_create(&t, 0, thr, 0);
	timespec_get(&ts, TIME_UTC); ts.tv_sec += 5;
	pthread_mutex_lock(&m); r = 0;
	while (!ready && r == 0) r = pthread_cond_timedwait(&c, &m, &ts);
	pthread_mutex_unlock(&m); check(r, "timespec_get deadline");
	pthread_join(t, 0); return 0; }
