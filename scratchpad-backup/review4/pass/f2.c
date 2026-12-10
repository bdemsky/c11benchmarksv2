/* -O1: carried phi tested by header (cloneable), used after the loop from another exit */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, z, w;
static void *t(void *arg) {
	int r = atomic_load(&x);
	atomic_store(&w, 1);
	while (r != 5) {
		if (atomic_load(&z)) break;
		r = atomic_load(&x);
	}
	assert(r != 4);
	return 0; }
static void *u(void *arg) {
	if (atomic_load(&w) == 1) {
		atomic_store(&x, 4);
	}
	atomic_store(&z, 1);
	return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, u, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	return 0; }
