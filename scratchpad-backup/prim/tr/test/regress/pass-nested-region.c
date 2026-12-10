/* An outer spin loop whose deciding read (x) comes before an inner spin
 * loop.  The inner loop's cds_spin_begin set the thread's block region to
 * its own, so when the outer backedge blocked, the runtime judged the
 * block by the inner loop's region and reported a false deadlock.  Each
 * loop now keeps its region in its own record (cds_spin_enter), which
 * cds_spin_exit restores.  GenMC: 1 complete execution. */
// EXPECT: -g -v1 => TruSt: complete executions: 1$
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
static atomic_int x, y;
static void *t(void *arg) {
	for (;;) {
		int a = atomic_load_explicit(&x, memory_order_acquire);
		while (!atomic_load_explicit(&y, memory_order_acquire)) ;
		if (a) break;
	}
	return 0;
}
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&y, 1); atomic_store(&x, 1);
	pthread_join(p, 0); return 0; }
