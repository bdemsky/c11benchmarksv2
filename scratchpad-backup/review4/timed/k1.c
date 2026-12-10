// worker polls NS semaphores with sem_trywait and sleeps between rounds
#include <pthread.h>
#include <semaphore.h>
#include <unistd.h>
#include <stdio.h>
#ifndef NS
#define NS 17
#endif
sem_t s[NS];
static void *T(void *a) {
	for (;;) {
		for (int i = 0; i < NS; i++) if (sem_trywait(&s[i]) == 0) return 0;
		usleep(1000);
	}
}
int main() {
	pthread_t t;
	for (int i = 0; i < NS; i++) sem_init(&s[i], 0, 0);
	pthread_create(&t, 0, T, 0);
#ifndef LOST
	sem_post(&s[NS - 1]);
#endif
	pthread_join(t, 0);
	return 0;
}
