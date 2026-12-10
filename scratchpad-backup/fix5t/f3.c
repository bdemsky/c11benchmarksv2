#include <pthread.h>
#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <errno.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int main() {
	struct timespec ts = { INT64_MAX, 0 }, now;
	pthread_mutex_lock(&m);
	int r = pthread_cond_timedwait(&c, &m, &ts);
	pthread_mutex_unlock(&m);
	clock_gettime(CLOCK_MONOTONIC, &now);
	printf("OUT r=%d (ETIMEDOUT=%d) now=%lld\n", r, ETIMEDOUT, (long long)now.tv_sec);
	return 0;
}
