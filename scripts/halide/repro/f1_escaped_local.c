/* F1 reduced: a plain store to a field of an escaping stack object is not
 * instrumented by CDSPass, so a later atomic load of that field (in another
 * thread, ordered after the store by release/acquire) reads a stale atomic
 * write made to the same stack slot earlier.  Mirrors Halide's
 * parking_control::park (queue_data.sleep_address = addr, plain) and
 * unpark_one/unpark_requeue (atomic_load_relaxed(&data->sleep_address)).
 * Natively always prints "ok". */
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

struct node { void *pad; uintptr_t addr; };   /* field at offset 8: a GEP */

static struct node *pub;     /* accessed only with __atomic builtins */
static int done;

static __attribute__((noinline)) void round_(uintptr_t want) {
	struct node n;
	n.addr = want;                                   /* plain store */
	__atomic_store_n(&pub, &n, __ATOMIC_RELEASE);    /* n escapes */
	while (__atomic_load_n(&done, __ATOMIC_ACQUIRE) != (int)want)
		sched_yield();
}

static void *worker(void *arg) {
	for (uintptr_t want = 1; want <= 2; want++) {
		struct node *p;
		while ((p = __atomic_exchange_n(&pub, NULL, __ATOMIC_ACQUIRE)) == NULL)
			sched_yield();
		uintptr_t a = __atomic_load_n(&p->addr, __ATOMIC_RELAXED);
		if (a != want) {
			printf("round %lu: atomic load read %lu, expected %lu\n",
			       (unsigned long)want, (unsigned long)a, (unsigned long)want);
			abort();
		}
		/* like unpark_requeue's atomic_store_relaxed(&data->sleep_address) */
		__atomic_store_n(&p->addr, (uintptr_t)99, __ATOMIC_RELAXED);
		__atomic_store_n(&done, (int)want, __ATOMIC_RELEASE);
	}
	return NULL;
}

int main(void) {
	pthread_t t;
	pthread_create(&t, NULL, worker, NULL);
	round_(1);
	round_(2);   /* same stack slot as round 1 */
	pthread_join(t, NULL);
	printf("ok\n");
	return 0;
}
