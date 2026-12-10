// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -g => Number of buggy executions: 0
/* pthread_getattr_np on model threads: the stack bounds must contain the
 * thread's own locals, and pthread_attr_destroy must work (V8 bring-up T2:
 * the model filled only stackaddr, so the size and cpuset were garbage). */
#define _GNU_SOURCE
#include <assert.h>
#include <pthread.h>
#include <stdint.h>
static void check(pthread_t t) {
	int local;
	pthread_attr_t a;
	void *addr; size_t size;
	assert(pthread_getattr_np(t, &a) == 0);
	assert(pthread_attr_getstack(&a, &addr, &size) == 0);
	assert(size >= 16384);
	assert((uintptr_t)&local >= (uintptr_t)addr && (uintptr_t)&local < (uintptr_t)addr + size);
	assert(pthread_attr_destroy(&a) == 0);
}
static void *f(void *x) { check(pthread_self()); return 0; }
int main() {
	pthread_t t[2];
	for (int i = 0; i < 2; i++) pthread_create(&t[i], 0, f, 0);
	for (int i = 0; i < 2; i++) pthread_join(t[i], 0);
	check(pthread_self());
	return 0;
}
