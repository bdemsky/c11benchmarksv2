// A 64-bit CAS loop and a 1-byte store into the same word: the byte store can never be lost.
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
union U { _Atomic uint64_t q; _Atomic uint8_t b[8]; } u;
static void *C(void *a) { for (int i = 0; i < 5; i++) atomic_fetch_add(&u.q, 1); return 0; }
int main() {
	pthread_t t; pthread_create(&t, 0, C, 0);
	atomic_store(&u.b[7], 0x5a);
	pthread_join(t, 0);
	uint64_t q = atomic_load(&u.q);
	if (q != 0x5a00000000000005ULL) { fprintf(stderr, "BUG q=%llx\n", (unsigned long long)q); abort(); }
	return 0;
}
