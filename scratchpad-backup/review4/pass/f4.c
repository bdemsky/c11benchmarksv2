/* spin loop whose only read is a volatile load through __seg_fs (left native) */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
static __thread volatile int flag;
_Atomic(volatile int *) pub;
atomic_int done;
static void *t(void *arg) {
	long off = (char *)&flag - (char *)__builtin_thread_pointer();
	volatile int __seg_fs *p = (volatile int __seg_fs *)off;
	atomic_store(&pub, &flag);
	while (*p == 0)
		;
	atomic_store(&done, 1);
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	volatile int *q;
	while ((q = atomic_load(&pub)) == 0)
		;
	*q = 1;
	pthread_join(p, 0);
	assert(atomic_load(&done) == 1);
	return 0; }
