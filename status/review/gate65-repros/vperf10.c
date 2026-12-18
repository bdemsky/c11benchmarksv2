/* Per-thread volatile counters (no sharing): 2 threads x 1e7 iterations. */
#include <pthread.h>
#include <stdio.h>
static volatile long c[2][8];
static void *w(void *a) { long i = (long)a; for (int k = 0; k < 10000000; k++) c[i][0]++; return 0; }
int main(void) {
	pthread_t a, b;
	pthread_create(&a, 0, w, (void *)0); pthread_create(&b, 0, w, (void *)1);
	pthread_join(a, 0); pthread_join(b, 0);
	printf("%ld %ld\n", c[0][0], c[1][0]);
	return 0;
}
