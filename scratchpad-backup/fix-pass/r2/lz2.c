#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int data; atomic_int out, stop;
static void *t(void *arg) {
	while (!atomic_load(&stop)) {
		pthread_mutex_lock(&m);
		int v = data;
		pthread_mutex_unlock(&m);
		if (v == 7) atomic_store(&out, 1);
	}
	return 0; }
static void *w(void *arg) { pthread_mutex_lock(&m); data = 7; pthread_mutex_unlock(&m); atomic_store(&stop, 1); return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, w, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	assert(atomic_load(&out) == 0);   /* can fail: t sees data==7 before stop */
	return 0; }
