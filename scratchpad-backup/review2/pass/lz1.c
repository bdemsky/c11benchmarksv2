#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int data; atomic_int out;
static void *t(void *arg) {
	for (;;) {
		pthread_mutex_lock(&m);
		if (data) { pthread_mutex_unlock(&m); break; }
		pthread_mutex_unlock(&m);
	}
	atomic_store(&out, 1);
	return 0; }
static void *w(void *arg) { pthread_mutex_lock(&m); data = 1; pthread_mutex_unlock(&m); return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, w, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	assert(atomic_load(&out) == 0);   /* fails in every real run */
	return 0; }
