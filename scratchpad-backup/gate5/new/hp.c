// a2 with the counter on the heap: producer bumps a mutex-protected heap counter and sleeps; consumer polls it under the mutex. H=0: malloc before create, H=1: malloc after create
#include <pthread.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#ifndef NR
#define NR 5
#endif
#ifndef H
#define H 1
#endif
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
int *counter;
static void *T(void *a) {
	pthread_mutex_lock(&m); while (!counter) { pthread_mutex_unlock(&m); usleep(1); pthread_mutex_lock(&m); } pthread_mutex_unlock(&m);
	int loc;
	for (int i = 0; i < NR; i++) {
		pthread_mutex_lock(&m); (*counter)++; pthread_mutex_unlock(&m);
		usleep(1000);
	}
	fprintf(stderr, "ADDR counter=%p local=%p diff=%ld\n", (void*)counter, (void*)&loc, (long)((char*)counter - (char*)&loc));
	return 0;
}
int main() {
	pthread_t t;
#if H == 0
	int *p = calloc(1, sizeof(int)); pthread_mutex_lock(&m); counter = p; pthread_mutex_unlock(&m);
#endif
	pthread_create(&t, 0, T, 0);
#if H == 1
	int *p = calloc(1, sizeof(int)); pthread_mutex_lock(&m); counter = p; pthread_mutex_unlock(&m);
#endif
	for (;;) {
		pthread_mutex_lock(&m); int c = *counter; pthread_mutex_unlock(&m);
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
