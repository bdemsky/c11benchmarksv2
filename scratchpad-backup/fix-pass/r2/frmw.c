#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
static _Atomic float f;
static atomic_int go;
static void *t(void *arg) { f += 1.0f; return 0; }
int main(void) { pthread_t p; atomic_init(&f, 0.0f); pthread_create(&p, 0, t, 0);
	pthread_join(p, 0);
	float v = atomic_load(&f);
	assert(v == 1.0f); return 0; }
