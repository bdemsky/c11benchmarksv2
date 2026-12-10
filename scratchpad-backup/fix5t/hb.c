// worker loop until stop, sleeping each iteration; main does work then stops it. V0: poll stop only; V1: re-store a "alive" flag each iteration (heartbeat); V2: main waits until alive seen before stopping
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <stdio.h>
#ifndef V
#define V 0
#endif
atomic_int stop, alive, data;
static void *T(void *a) {
	while (!atomic_load(&stop)) {
#if V >= 1
		atomic_store(&alive, 1);
#endif
		usleep(1000);
	}
	return 0;
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, T, 0);
	atomic_store(&data, 1);
#if V == 3
	atomic_store(&alive, 0);
#endif
#if V >= 2
	while (!atomic_load(&alive)) usleep(1000);
#endif
	atomic_store(&stop, 1);
	pthread_join(t, 0);
	printf("OUT done\n");
	return 0;
}
