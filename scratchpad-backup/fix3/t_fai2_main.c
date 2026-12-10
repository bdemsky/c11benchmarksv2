#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, y, z, out;
void *t(void *arg);
int main(void) { pthread_t p; atomic_store(&y, 1); pthread_create(&p, 0, t, 0);
	pthread_join(p, 0);
	assert(atomic_load(&out) == 0);   /* fails in every real run */
	return 0; }
