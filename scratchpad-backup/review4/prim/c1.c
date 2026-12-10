// static condvar used, destroyed, then used again: first use in 2nd life is timedwait (main) or signal (child)
#include <pthread.h>
#include <time.h>
#include <stdio.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int flag;
void *t(void *a) {
	pthread_mutex_lock(&m);
	flag = 1;
	pthread_cond_signal(&c);
	pthread_mutex_unlock(&m);
	return 0;
}
int main() {
	pthread_t th;
#ifdef LIFE1
	pthread_cond_signal(&c);
	pthread_cond_destroy(&c);
#endif
	pthread_create(&th, 0, t, 0);
	struct timespec ts;
	clock_gettime(CLOCK_REALTIME, &ts);
	ts.tv_sec += 1000;
	pthread_mutex_lock(&m);
	while (!flag) {
#ifdef UNTIMED
		pthread_cond_wait(&c, &m);
#else
		int r = pthread_cond_timedwait(&c, &m, &ts);
		(void)r;
#endif
	}
	pthread_mutex_unlock(&m);
	pthread_join(th, 0);
	printf("OUT ok\n");
	return 0;
}
