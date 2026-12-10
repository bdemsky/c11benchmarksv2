// atomic store to read-only memory: a program bug that should be reported like any other crash
#include <stdatomic.h>
#include <pthread.h>
#include <stdio.h>
#include <sys/mman.h>
static void *T(void *a) { return 0; }
int main() {
	pthread_t t; pthread_create(&t, 0, T, 0); pthread_join(t, 0);
	atomic_int *p = mmap(0, 4096, PROT_READ, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	atomic_store(p, 1);
	printf("OUT not reached\n");
	return 0;
}
