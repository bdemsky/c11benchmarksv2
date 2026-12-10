// lone yield livelock: main waits for a flag that the other thread never sets (it is blocked on the mutex main holds). CK: loop also reads the clock (a "still waiting" watchdog)
#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
#include <time.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
atomic_int flag;
void *T(void *a) { pthread_mutex_lock(&m); atomic_store(&flag, 1); pthread_mutex_unlock(&m); return 0; }
int main() {
	pthread_t t; pthread_mutex_lock(&m); pthread_create(&t, 0, T, 0);
	struct timespec s, n; clock_gettime(CLOCK_MONOTONIC, &s); int warned = 0;
	while (!atomic_load(&flag)) {
#ifdef CK
		clock_gettime(CLOCK_MONOTONIC, &n);
		if (!warned && n.tv_sec - s.tv_sec > 5) { fprintf(stderr, "still waiting\n"); warned = 1; }
#endif
		sched_yield();
	}
	pthread_mutex_unlock(&m); pthread_join(t, 0); return 0;
}
