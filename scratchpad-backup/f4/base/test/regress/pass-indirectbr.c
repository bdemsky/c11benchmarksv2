/* A spin loop whose backedge is a computed goto (indirectbr).  CDSPass
 * splits backedges to put cds_spin_exit on them; SplitEdge cannot split an
 * indirectbr edge and returned NULL, and clang crashed.  Such loops are no
 * longer marked (the compile is the test; -g then runs the loop
 * unreduced, so it needs an event bound). */
// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -g -b 200 => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *t(void *arg) {
	static void *tbl[] = { &&again, &&done };
again:
	goto *tbl[atomic_load(&x) & 1];
done:
	return 0;
}
int main(void) {
	pthread_t p;
	pthread_create(&p, 0, t, 0);
	atomic_store(&x, 1);
	pthread_join(p, 0);
	return 0;
}
