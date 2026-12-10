// Spin (yield) on an atomic flag until a deadline, then give up and release the mutex the other thread needs.
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <time.h>
#include <sched.h>
#ifndef MS
#define MS 50
#endif
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
atomic_int flag;
static long long now_ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000000LL + t.tv_nsec; }
static void *T(void *a) { pthread_mutex_lock(&m); atomic_store(&flag, 1); pthread_mutex_unlock(&m); return 0; }
int main() {
	pthread_t t;
	pthread_mutex_lock(&m);
	pthread_create(&t, 0, T, 0);
	long long dl = now_ns() + MS * 1000000LL;
	while (!atomic_load(&flag) && now_ns() < dl) sched_yield();
	pthread_mutex_unlock(&m);
	pthread_join(t, 0);
	printf("OUT ok\n");
	return 0;
}
