/* while loop whose first test uses a value loaded before the loop */
#include <pthread.h>
#include <stdatomic.h>
atomic_int x, seen;
static void *t(void *arg) {
	int r = atomic_load(&x);
	atomic_store(&seen, 1);
	while (r != 5)
		r = atomic_load(&x);
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&x, 5);
	pthread_join(p, 0);
	return 0; }
