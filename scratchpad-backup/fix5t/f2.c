// A wait with a "forever" deadline that nobody signals: the program deadlocks.
#include <pthread.h>
#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <semaphore.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER; int ready; sem_t s;
int main() {
	struct timespec ts = { INT64_MAX, 0 };
#ifdef FINITE
	clock_gettime(CLOCK_REALTIME, &ts); ts.tv_sec += 3600;
#endif
	int n = 0;
#ifdef SEM
	sem_init(&s, 0, 0);
	while (sem_timedwait(&s, &ts) != 0) n++;
#else
	pthread_mutex_lock(&m);
	while (!ready) { pthread_cond_timedwait(&c, &m, &ts); n++; }
	pthread_mutex_unlock(&m);
#endif
	printf("OUT n=%d\n", n);
	return 0;
}
