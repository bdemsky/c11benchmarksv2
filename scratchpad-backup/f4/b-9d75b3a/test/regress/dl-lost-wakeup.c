// EXPECT: -g => Deadlock detected
/* lost wakeup: the waiter tests the flag without the lock */
/* lost wakeup: the waiter checks without the lock -> can wait forever */
#include <pthread.h>
#include <stdatomic.h>
static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t c = PTHREAD_COND_INITIALIZER;
static atomic_int ready;
static void *waiter(void *a) {
	if (!atomic_load(&ready)) {
		pthread_mutex_lock(&m);
		pthread_cond_wait(&c, &m);
		pthread_mutex_unlock(&m);
	}
	return 0;
}
int main(void) {
	pthread_t t; pthread_create(&t, 0, waiter, 0);
	atomic_store(&ready, 1);
	pthread_mutex_lock(&m); pthread_cond_signal(&c); pthread_mutex_unlock(&m);
	pthread_join(t, 0); return 0;
}
