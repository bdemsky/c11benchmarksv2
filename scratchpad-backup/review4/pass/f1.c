/* -O0: local stored in loop, read after the loop */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, y;
static void *t(void *arg) {
	int tmp = 0;
	for (;;) {
		if (atomic_load(&x)) break;
		tmp = atomic_load(&y);
	}
	assert(tmp != 1);   /* fails: y=1 read, then x=1 */
	return 0; }
static void *w(void *arg) {
	atomic_store(&y, 1);
	atomic_store(&x, 1);
	return 0; }
int main(void) { pthread_t p, q; pthread_create(&p, 0, t, 0); pthread_create(&q, 0, w, 0);
	pthread_join(p, 0); pthread_join(q, 0);
	return 0; }
