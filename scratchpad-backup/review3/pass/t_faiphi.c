/* FAI ZNE loop whose exit tests a value read after dec in the previous iteration */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, b, go, out;
static void *t(void *arg) {
	int r = atomic_load(&b);
	atomic_store(&go, 1);
	for (;;) {
		atomic_fetch_add(&x, 1);
		if (r) break;
		atomic_fetch_sub(&x, 1);
		r = atomic_load(&b);
	}
	atomic_store(&out, 1);
	return 0; }
static void *w(void *arg) {
	while (!atomic_load(&go)) ;
	atomic_store(&b, 1);
	return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, w, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	assert(atomic_load(&out) == 0);   /* fails in every real run */
	return 0; }
