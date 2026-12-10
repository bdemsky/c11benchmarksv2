// EXPECT: -x300 => Deadlock detected
// EXPECT: -g => Deadlock detected
// TIMEOUT: 60
// ABBA on two read-write locks.  In fuzzing mode the rwlock waits were
// yield-and-retry loops, so the deadlocked threads spun forever and the run
// never ended; they now wait on the lock word and the deadlock is reported.
#include <pthread.h>
pthread_rwlock_t a = PTHREAD_RWLOCK_INITIALIZER, b = PTHREAD_RWLOCK_INITIALIZER;
void *w(void *x) {
	pthread_rwlock_wrlock(&b); pthread_rwlock_wrlock(&a);
	pthread_rwlock_unlock(&a); pthread_rwlock_unlock(&b);
	return 0;
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, w, 0);
	pthread_rwlock_wrlock(&a); pthread_rwlock_wrlock(&b);
	pthread_rwlock_unlock(&b); pthread_rwlock_unlock(&a);
	pthread_join(t, 0);
	return 0;
}
