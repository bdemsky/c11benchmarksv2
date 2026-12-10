#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
static void *t(void *arg) {
	int r = atomic_load(&y);
	while (r != atomic_load(&x))
		r = atomic_load(&y);
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&y, 5);
	pthread_join(p, 0);
	return 0; }
