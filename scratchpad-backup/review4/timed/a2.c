// Producer bumps a mutex-protected plain counter and sleeps; consumer polls it under the mutex.
#include <pthread.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
#ifndef NR
#define NR 5
#endif
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
int counter;
static void *T(void *a) {
	for (int i = 0; i < NR; i++) {
		pthread_mutex_lock(&m); counter++; pthread_mutex_unlock(&m);
		usleep(1000);
	}
	return 0;
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, T, 0);
	for (;;) {
		pthread_mutex_lock(&m); int c = counter; pthread_mutex_unlock(&m);
		if (c >= NR) break;
		usleep(1000);
	}
	pthread_join(t, 0);
#ifdef BUG
	assert(0);
#endif
	printf("OUT done\n");
	return 0;
}
