/* FAI ZNE: after dec, one path back to the header has a side effect.
 * Plain C11 _Atomic operators, so -O0 has no temporaries. */
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
_Atomic int x, y, z, out;
static void *t(void *arg) {
	for (;;) {
		if (z) break;
		x++;
		x--;
		if (y) { z = 1; continue; }
	}
	out = 1;
	return 0; }
int main(void) { pthread_t p; y = 1; pthread_create(&p, 0, t, 0);
	pthread_join(p, 0);
	assert(out == 0);   /* fails in every real run */
	return 0; }
