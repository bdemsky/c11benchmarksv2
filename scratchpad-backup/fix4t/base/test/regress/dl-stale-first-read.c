// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// A spin loop whose first read of a location is stale while a later read
// of it in the same iteration (the failed CAS) saw the latest write is not
// stuck: a retry redoes the first read.  An intermediate version of the
// repeated-timeout rework checked only the last access to each location
// and reported a false deadlock on GenMC's data-structures/treiber-stack;
// reduced here.
#include <pthread.h>
#include <stdatomic.h>
atomic_int top, nxt;
void *pop(void *a){
	while (1) {
		int t = atomic_load(&top);
		if (t == 0) return 0;
		int n = atomic_load(&nxt);
		if (atomic_compare_exchange_strong(&top, &t, n)) return 0;
	}
}
void *push(void *a){ atomic_store(&nxt, 0); atomic_store(&top, 2); return 0; }
int main(){ pthread_t p, q;
	atomic_store(&top, 1);
	pthread_create(&p, 0, pop, 0); pthread_create(&q, 0, push, 0);
	pthread_join(p, 0); pthread_join(q, 0); return 0; }
