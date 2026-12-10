// release store of a 64-bit atomic, acquire load of its low 32 bits (as futex users do): the hb edge must survive
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <unistd.h>
_Atomic uint64_t flag;
int data;
static void *A(void *a) {
	data = 42;
	atomic_store_explicit(&flag, 1, memory_order_release);
	return 0;
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, A, 0);
	_Atomic uint32_t *lo = (_Atomic uint32_t *)&flag;
#ifdef SAME
	while (atomic_load_explicit(&flag, memory_order_acquire) == 0) sched_yield();
#else
	while (atomic_load_explicit(lo, memory_order_acquire) == 0) sched_yield();
#endif
	printf("OUT data=%d\n", data);
	pthread_join(t, 0);
	return 0;
}
