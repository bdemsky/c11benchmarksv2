/* With -mcx16, the 16-byte CAS and loads of an ABA-tagged pointer stay
 * native: the pass instruments 1, 2, 4 and 8-byte atomics only, so the
 * model never sees them.  The outer loop was marked as a spin loop, and
 * since the CAS's write did not count as an effect, -g blocked the
 * iteration that pushed and missed the second push that breaks the
 * assertion.  Loops with atomics left native are no longer marked (and
 * get no cds_spin_annot).  The loop then runs unreduced: -g needs a
 * small event bound. */
// CFLAGS: -mcx16
// EXPECT: -g -b 300 => Program has hit assertion
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
typedef struct { void *p; unsigned long tag; } tp;
static _Atomic tp head;
static atomic_int done;
static void *t(void *arg) {
	/* each iteration pushes a tag: an effect */
	do {
		tp o = atomic_load(&head), n;
		do { n.p = o.p; n.tag = o.tag + 1; } while (!atomic_compare_exchange_weak(&head, &o, n));
	} while (!atomic_load(&done));
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&done, 1);
	pthread_join(p, 0);
	tp h = atomic_load(&head);
	assert(h.tag == 1);   /* really fails: the thread can push twice before it sees done */
	return 0; }
