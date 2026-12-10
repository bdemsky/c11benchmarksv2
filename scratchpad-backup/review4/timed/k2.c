// polling loop that checks NM mutex-protected flags and sleeps
#include <pthread.h>
#include <unistd.h>
#include <stdio.h>
#ifndef NM
#define NM 9
#endif
pthread_mutex_t m[NM]; int flag[NM];
static void *T(void *a) {
	for (;;) {
		for (int i = 0; i < NM; i++) { pthread_mutex_lock(&m[i]); int f = flag[i]; pthread_mutex_unlock(&m[i]); if (f) return 0; }
		usleep(1000);
	}
}
int main() {
	pthread_t t;
	for (int i = 0; i < NM; i++) pthread_mutex_init(&m[i], 0);
	pthread_create(&t, 0, T, 0);
	pthread_mutex_lock(&m[NM-1]); flag[NM-1] = 1; pthread_mutex_unlock(&m[NM-1]);
	pthread_join(t, 0);
	return 0;
}
