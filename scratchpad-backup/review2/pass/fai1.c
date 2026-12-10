/* FAI inc ... dec, then: v==1 -> next iteration; else a block that can leave the loop */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, y, z, out;
static void *t(void *arg) {
	for (;;) {
		atomic_fetch_add(&x, 1);
		int v = atomic_load(&y);
		atomic_fetch_sub(&x, 1);
		if (v == 1) continue;
		if (atomic_load(&z)) break;
	}
	atomic_store(&out, 1);
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&z, 1);
	pthread_join(p, 0);
	assert(atomic_load(&out) == 0);  /* really fails: t always leaves */
	return 0; }
