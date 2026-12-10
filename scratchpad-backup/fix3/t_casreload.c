/* CAS loop that reloads after a failure, with a stop check first */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, stop, go, out;
static void *t(void *arg) {
	int r = atomic_load(&x);
	atomic_store(&go, 1);
	for (;;) {
		if (atomic_load(&stop)) return 0;
		int e = r;
		if (atomic_compare_exchange_strong(&x, &e, r + 1)) break;
		r = atomic_load(&x);
	}
	atomic_store(&out, 1);
	return 0; }
static void *w(void *arg) {
	while (!atomic_load(&go)) ;
	atomic_store(&x, 5);
	return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, w, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	assert(atomic_load(&out) == 0);   /* fails in every real run */
	return 0; }
