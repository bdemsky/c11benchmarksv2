// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x20 => Number of buggy executions: 0
// DuckStation bring-up: main holds a read lock; another thread's
// tryrdlock succeeds, it unlocks, then its trywrlock must fail with EBUSY.
// Every execution reported a deadlock: the try-writer blocked on the
// readers of the first word (round 3, finding 4).
#include <pthread.h>
#include <errno.h>
#include <assert.h>
static pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
static int c, d;
static void *t2(void *x) { c = pthread_rwlock_tryrdlock(&rw); if (!c) pthread_rwlock_unlock(&rw);
	d = pthread_rwlock_trywrlock(&rw); return x; }
static void *nop(void *x) { return x; }
int main(void) {
	pthread_t th;
	pthread_create(&th, 0, nop, 0); pthread_join(th, 0);
	int e = pthread_rwlock_tryrdlock(&rw);
	pthread_create(&th, 0, t2, 0); pthread_join(th, 0);
	assert(e == 0 && c == 0 && d == EBUSY);
	pthread_rwlock_unlock(&rw);
	return 0; }
