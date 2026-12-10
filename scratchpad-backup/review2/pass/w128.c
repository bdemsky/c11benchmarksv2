/* 16-byte atomic (ABA-tagged pointer) with -mcx16: atomics left native */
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
