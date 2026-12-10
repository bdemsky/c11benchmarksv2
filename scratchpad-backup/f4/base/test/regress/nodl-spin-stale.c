// EXPECT: -x200 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
// TIMEOUT: 60
// The lone-spinner livelock check must not fire when the writer has
// finished: a fuzzing read may still return the old value a few times,
// but the loop ends once it sees the store.
#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
atomic_int f, g;
void *t(void *a) {
	atomic_store_explicit(&f, 1, memory_order_relaxed);
	atomic_store_explicit(&g, 1, memory_order_relaxed);
	return 0;
}
int main() {
	pthread_t a;
	pthread_create(&a, 0, t, 0);
	while (!atomic_load_explicit(&f, memory_order_relaxed))
		;
	while (!atomic_load_explicit(&g, memory_order_relaxed))
		sched_yield();
	pthread_join(a, 0);
	return 0;
}
