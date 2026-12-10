// T re-stores the same value each iteration; main overwrites it in between.
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
#ifndef NR
#define NR 5
#endif
atomic_int x, stop;
static void *T(void *a) {
	while (!atomic_load(&stop)) { atomic_store(&x, 1); usleep(1); }
	return 0;
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, T, 0);
	for (int i = 0; i < NR; i++) {
		atomic_store(&x, 0);
		while (atomic_load(&x) == 0) usleep(1);
	}
	atomic_store(&stop, 1);
	pthread_join(t, 0);
#ifdef BUG
	assert(0);
#endif
	printf("OUT done\n");
	return 0;
}
