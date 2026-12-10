// Correct program: wait up to NR polls for a worker that is itself waiting for us; then tell it to go.
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <stdio.h>
#ifndef NR
#define NR 50
#endif
atomic_int ready, go;
static void *T(void *a) {
	while (!atomic_load(&go)) usleep(1000);
	atomic_store(&ready, 1);
	return 0;
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, T, 0);
	for (int i = 0; i < NR && !atomic_load(&ready); i++) usleep(1000);   /* grace period */
	atomic_store(&go, 1);
	pthread_join(t, 0);
	printf("OUT done\n");
	return 0;
}
