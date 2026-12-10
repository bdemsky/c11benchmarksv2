/* An outer CAS retry loop (marked never to be reported as a deadlock)
 * around an inner spin loop (reported normally).  The inner loop's
 * cds_spin_begin(1) replaced the outer loop's mark, and the outer loop's
 * block was reported as a false deadlock.  Each loop now restores its own
 * region and mark from its record.  GenMC: 2 complete executions. */
// EXPECT: -g -v1 => TruSt: complete executions: 2$
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
static atomic_int x, y;
static void *t(void *arg) {
	int r = atomic_load(&x);
	for (;;) {
		while (!atomic_load(&y)) ;
		if (atomic_compare_exchange_strong(&x, &r, 42)) break;
	}
	return 0;
}
static void *u(void *arg) { atomic_store(&x, 7); return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, u, 0);
	atomic_store(&y, 1);
	pthread_join(p, 0); pthread_join(q, 0); return 0; }
