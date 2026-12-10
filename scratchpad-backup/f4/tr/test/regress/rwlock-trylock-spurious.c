// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x300 => Number of buggy executions: 0
// Read-write try-locks failed while no thread held the lock (checked
// against an explicit-state reference model of the primitives): a
// try-writer failed on the first word of another try-writer that was
// about to fail too (both failed, h == 0), and a try-lock failed on a word
// of a writer whose unlock had already let a reader in (r0 == 8).  The
// first word now tells a writer's state (taking/releasing, waiting for
// readers, holding), and try-locks fail only on a held lock.
#include <pthread.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int h;
void *t0(void *a) {
	long r = 0;
	pthread_rwlock_rdlock(&rw); r = r * 3 + h; pthread_rwlock_unlock(&rw);
	if (pthread_rwlock_trywrlock(&rw) == 0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r * 3 + 2;
	return (void *)r;
}
void *t1(void *a) {
	long r = 0;
	if (pthread_rwlock_trywrlock(&rw) == 0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r * 3 + 2;
	return (void *)r;
}
int main() {
	pthread_t p0, p1;
	void *r0, *r1;
	pthread_create(&p0, 0, t0, 0);
	pthread_create(&p1, 0, t1, 0);
	pthread_join(p0, &r0);
	pthread_join(p1, &r1);
	long a = (long)r0, b = (long)r1;
	/* the reference model's outcomes */
	assert((h == 2 && a == 0 && b == 2) || (h == 2 && a == 2 && b == 0) ||
	       (h == 4 && a == 0 && b == 0) || (h == 4 && a == 2 && b == 0));
	return 0;
}
