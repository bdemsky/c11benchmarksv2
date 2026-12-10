/* The canonical FAI ZNE loop (inc; exit test; dec) is still reduced:
 * GenMC gives 1 complete and 1 blocked execution. */
// EXPECT: -g -v1 => TruSt: complete executions: 1$
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, y;
static void *t(void *arg) {
	for (;;) {
		atomic_fetch_add(&x, 1);
		if (atomic_load(&y)) break;
		atomic_fetch_sub(&x, 1);
	}
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0); atomic_store(&y, 1);
	pthread_join(p, 0); assert(atomic_load(&x) == 1); return 0; }
