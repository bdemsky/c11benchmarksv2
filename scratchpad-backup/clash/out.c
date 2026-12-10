#include <pthread.h>
#include <stdio.h>
#include <stdatomic.h>
atomic_int x;
static void *f(void *a) { atomic_store(&x, 1); return 0; }
int main() {
	pthread_t t; pthread_create(&t, 0, f, 0);
	for (int i = 0; i < 2000; i++) printf("line %d of the program output\n", i);
	pthread_join(t, 0);
	return 0;
}
