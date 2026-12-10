/* loop whose only atomic write is an uninstrumented atomicrmw fadd */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
static _Atomic float f;
static atomic_int done;
static void *t(void *arg) {
	do { f += 1.0f; } while (!atomic_load(&done));
	return 0; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0);
	atomic_store(&done, 1);
	pthread_join(p, 0); return 0; }
