#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x, y, z, out;
void *t(void *arg);
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&z, 1);
	pthread_join(p, 0);
	assert(atomic_load(&out) == 0);  /* really fails: t always leaves once z is 1 */
	return 0; }
