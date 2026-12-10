/* read until two consecutive reads agree; the result is used afterwards */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, go, out;
static void *t(void *arg) {
	int a = atomic_load(&x), b;
	atomic_store(&go, 1);
	for (;;) {
		b = atomic_load(&x);
		if (a == b) break;
		a = b;
	}
	if (b == 5) atomic_store(&out, 1);
	return 0; }
static void *w(void *arg) {
	while (!atomic_load(&go)) ;
	atomic_store(&x, 5);
	return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, w, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	assert(atomic_load(&out) == 0);   /* fails when the writer runs between the two reads */
	return 0; }
