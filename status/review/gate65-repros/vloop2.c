/* Worker thread loops over a volatile bound while main waits in join. */
#include <stdio.h>
#include <pthread.h>
volatile int n = 100000;
static void *w(void *a) { long s = 0; for (int i = 0; i < n; i++) s += i; return (void*)s; }
int main(void) {
	pthread_t t; void *r;
	pthread_create(&t, 0, w, 0);
	pthread_join(t, &r);
	printf("sum %ld\n", (long)r);
	return 0;
}
