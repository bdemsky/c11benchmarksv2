/* sched_yield loops that end, while the only other thread is blocked:
 * the lone-spin check took them for livelocks.  It updated the thread's
 * write count before comparing it (so atomic writes never counted), did
 * not count lock/unlock as effects, and took a yield after no read at all
 * (a loop bounded by a local counter) as spinning. */
// EXPECT: -x 2 => Number of buggy executions: 0
// TIMEOUT: 120
#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
#define N 12000	/* more than the lone-spin limit */
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int count, done;
atomic_int items;
void *waiter(void *a) {
	pthread_mutex_lock(&m);
	while (!done)
		pthread_cond_wait(&c, &m);
	pthread_mutex_unlock(&m);
	return 0;
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, waiter, 0);
	for (int i = 0; i < N; i++) {	/* progress under the mutex */
		pthread_mutex_lock(&m); count++; pthread_mutex_unlock(&m);
		sched_yield();
	}
	for (int i = 0; i < N; i++) {	/* an atomic write per yield */
		atomic_fetch_add(&items, 1);
		sched_yield();
	}
	for (int i = 0; i < N; i++)	/* bounded by a local counter */
		sched_yield();
	pthread_mutex_lock(&m); done = 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
	pthread_join(t, 0);
	return 0;
}
