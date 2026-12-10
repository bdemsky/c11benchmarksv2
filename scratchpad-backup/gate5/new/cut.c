// A sleep-polls a flag nobody sets (a hung background thread, cut off in -g); B runs a bounded
// grace-period poll of NB iterations and then hits an assertion.  The assertion must be reported.
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <assert.h>
#include <stdio.h>
#ifndef NB
#define NB 400
#endif
atomic_int never, go;
void *A(void *a) { while (!atomic_load(&never)) usleep(1000); return 0; }
void *B(void *a) { for (int i = 0; i < NB && !atomic_load(&go); i++) usleep(1000); assert(0 && "B gave up"); return 0; }
int main() {
	pthread_t a, b;
	pthread_create(&a, 0, A, 0);
	pthread_create(&b, 0, B, 0);
	pthread_join(b, 0);
	return 0;
}
