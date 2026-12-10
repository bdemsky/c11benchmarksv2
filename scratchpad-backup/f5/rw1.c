// rwlock scenarios (V)
#include <pthread.h>
#include <stdatomic.h>
#include <errno.h>
#include <stdio.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
atomic_int stage;
int shared;
#if V == 0
// child read-locks and exits holding it; main joins; a new child (same slot) read-locks and unlocks once:
// the lock is still read-held by the dead thread, so main's trywrlock must fail
void *a(void *x) { pthread_rwlock_rdlock(&rw); return 0; }
void *b(void *x) { pthread_rwlock_rdlock(&rw); pthread_rwlock_unlock(&rw); pthread_rwlock_unlock(&rw); return 0; }
int main() {
	pthread_t t;
	pthread_create(&t, 0, a, 0); pthread_join(t, 0);
	pthread_create(&t, 0, b, 0); pthread_join(t, 0);
	printf("OUT trywrlock=%d\n", pthread_rwlock_trywrlock(&rw));
	return 0;
}
#elif V == 1
// 3 generations of joined threads + readers/writer: counts must be exact
void *rd(void *x) { pthread_rwlock_rdlock(&rw); int v = shared; pthread_rwlock_unlock(&rw); return (void*)(long)v; }
void *wr(void *x) { pthread_rwlock_wrlock(&rw); shared++; pthread_rwlock_unlock(&rw); return 0; }
int main() {
	pthread_t t[3];
	for (int g = 0; g < 2; g++) {
		pthread_create(&t[0], 0, wr, 0); pthread_create(&t[1], 0, rd, 0);
		pthread_join(t[0], 0); pthread_join(t[1], 0);
	}
	assert(shared == 2);
	return 0;
}
#elif V == 2
// child joined by a sibling, not by main: words handed sideways; then both use the lock
pthread_t ta;
void *a(void *x) { pthread_rwlock_rdlock(&rw); pthread_rwlock_unlock(&rw); return 0; }
void *c(void *x) { pthread_rwlock_wrlock(&rw); shared++; pthread_rwlock_unlock(&rw); return 0; }
void *b(void *x) { pthread_t tc; pthread_join(ta, 0); pthread_create(&tc, 0, c, 0);
	pthread_rwlock_rdlock(&rw); pthread_rwlock_unlock(&rw); pthread_join(tc, 0); return 0; }
int main() {
	pthread_t tb, td;
	pthread_create(&ta, 0, a, 0); pthread_create(&tb, 0, b, 0);
	pthread_create(&td, 0, c, 0);
	pthread_join(tb, 0); pthread_join(td, 0);
	assert(shared == 2);
	return 0;
}
#elif V == 3
// reader on main's (first) word; child trywrlock and tryrdlock
void *a(void *x) { int r = pthread_rwlock_trywrlock(&rw); assert(r == EBUSY);
	r = pthread_rwlock_tryrdlock(&rw); assert(r == 0); pthread_rwlock_unlock(&rw); return 0; }
int main() {
	pthread_t t;
	pthread_rwlock_rdlock(&rw);
	pthread_create(&t, 0, a, 0); pthread_join(t, 0);
	pthread_rwlock_unlock(&rw);
	assert(pthread_rwlock_trywrlock(&rw) == 0);
	pthread_rwlock_unlock(&rw);
	return 0;
}
#elif V == 4
// two try-writers and a try-reader, nobody holds the lock at start: writers exclude each other
atomic_int in;
void *a(void *x) { if (pthread_rwlock_trywrlock(&rw) == 0) { assert(atomic_fetch_add(&in, 1) == 0); atomic_fetch_sub(&in, 1); pthread_rwlock_unlock(&rw); } return 0; }
void *r(void *x) { if (pthread_rwlock_tryrdlock(&rw) == 0) { assert(atomic_load(&in) == 0); pthread_rwlock_unlock(&rw); } return 0; }
int main() {
	pthread_t t1, t2, t3;
	pthread_create(&t1, 0, a, 0); pthread_create(&t2, 0, a, 0); pthread_create(&t3, 0, r, 0);
	pthread_join(t1, 0); pthread_join(t2, 0); pthread_join(t3, 0);
	return 0;
}
#endif
