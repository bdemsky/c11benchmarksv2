// a2 (round-4 timed finding 2) with the shared state in a worker thread's stack frame: worker W keeps
// {mutex, counter} as a local, creates producer P with a pointer to it, polls the counter, joins P.
#include <pthread.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
#ifndef NR
#define NR 5
#endif
struct shared { pthread_mutex_t m; int counter; };
static void *P(void *a) {
	struct shared *s = a; int loc;
	for (int i = 0; i < NR; i++) {
		pthread_mutex_lock(&s->m); s->counter++; pthread_mutex_unlock(&s->m);
		usleep(1000);
	}
	fprintf(stderr, "ADDR counter=%p local=%p diff=%ld\n", (void*)&s->counter, (void*)&loc, (long)((char*)&s->counter - (char*)&loc));
	return 0;
}
static void *W(void *a) {
	struct shared s = { PTHREAD_MUTEX_INITIALIZER, 0 };
	pthread_t t;
	pthread_create(&t, 0, P, &s);
	for (;;) {
		pthread_mutex_lock(&s.m); int c = s.counter; pthread_mutex_unlock(&s.m);
		if (c >= NR) break;
		usleep(1000);
	}
	pthread_join(t, 0);
	return 0;
}
int main() {
	pthread_t w;
	pthread_create(&w, 0, W, 0);
	pthread_join(w, 0);
#ifdef BUG
	assert(0);
#endif
	printf("OUT done\n");
	return 0;
}
