/* FAI ZNE: after dec, one path back to the header has a side effect */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, y, z, out;
static void *t(void *arg) {
	for (;;) {
		if (atomic_load(&z)) break;
		atomic_fetch_add(&x, 1);
		atomic_fetch_sub(&x, 1);
		if (atomic_load(&y)) { atomic_store(&z, 1); continue; }
	}
	atomic_store(&out, 1);
	return 0; }
int main(void) { pthread_t p, q; atomic_store(&y, 1); pthread_create(&p, 0, t, 0);
	pthread_join(p, 0);
	assert(atomic_load(&out) == 0);   /* fails in every real run */
	return 0; }
