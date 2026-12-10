// EXPECT: -x3 => Number of complete, bug-free executions: 3
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// TIMEOUT: 30
// glibc's PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP stores the
// kind (2) in __flags at byte 48, which libmodel used as a lock word: it
// looked like two read locks, so the first wrlock of a lone thread waited
// forever (libgnutls's constructor hung every program linking it).  The
// lock words are now bytes 0..47, which every initializer zeroes.  The
// other static initializers and an attribute kind must work too.
#define _GNU_SOURCE 1
#include <pthread.h>
#include <assert.h>
static pthread_rwlock_t l1 = PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP;
static pthread_rwlock_t l2 = PTHREAD_RWLOCK_INITIALIZER;
static pthread_rwlock_t l3;
int x;
void *t(void *a) {
	pthread_rwlock_rdlock(&l1); (void)x; pthread_rwlock_unlock(&l1);
	return 0;
}
int main() {
	pthread_rwlockattr_t at;
	pthread_rwlockattr_init(&at);
	pthread_rwlockattr_setkind_np(&at, PTHREAD_RWLOCK_PREFER_WRITER_NONRECURSIVE_NP);
	pthread_rwlock_init(&l3, &at);
	pthread_t a;
	pthread_create(&a, 0, t, 0);
	pthread_rwlock_wrlock(&l1); x = 1; pthread_rwlock_unlock(&l1);
	assert(pthread_rwlock_trywrlock(&l2) == 0); pthread_rwlock_unlock(&l2);
	assert(pthread_rwlock_trywrlock(&l3) == 0); pthread_rwlock_unlock(&l3);
	pthread_join(a, 0);
	return 0;
}
