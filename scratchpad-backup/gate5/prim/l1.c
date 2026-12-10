// main spins on a test-and-set lock whose holder is in a timed wait (W selects which) before releasing
#include <pthread.h>
#include <stdatomic.h>
#include <semaphore.h>
#include <unistd.h>
#include <poll.h>
#include <time.h>
#include <stdio.h>
atomic_int lk, started;
sem_t s;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
void *holder(void *a) {
	atomic_exchange(&lk, 1);
	atomic_store(&started, 1);
	struct timespec ts;
	clock_gettime(CLOCK_REALTIME, &ts);
	ts.tv_nsec += 20000000; if (ts.tv_nsec >= 1000000000) { ts.tv_sec++; ts.tv_nsec -= 1000000000; }
#if W == 0
	usleep(20000);
#elif W == 1
	sem_timedwait(&s, &ts);
#elif W == 2
	pthread_mutex_lock(&m); pthread_cond_timedwait(&c, &m, &ts); pthread_mutex_unlock(&m);
#elif W == 3
	poll(NULL, 0, 20);
#elif W == 4
	int p[2]; pipe(p); struct pollfd pf = { p[0], POLLIN, 0 }; poll(&pf, 1, 20);
#elif W == 5
	pthread_mutex_t m2 = PTHREAD_MUTEX_INITIALIZER; pthread_mutex_lock(&m2); pthread_mutex_timedlock(&m2, &ts);
#endif
	atomic_store(&lk, 0);
	return 0;
}
int main() {
	pthread_t t;
	sem_init(&s, 0, 0);
	pthread_create(&t, 0, holder, 0);
	while (!atomic_load(&started)) sched_yield();
	while (atomic_exchange(&lk, 1)) ;
	atomic_store(&lk, 0);
	pthread_join(t, 0);
	printf("OUT ok\n");
	return 0;
}
