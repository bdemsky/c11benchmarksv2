// stress: concurrent mixed-width atomics; byte 7 is only ever written with 0x5a (invariant), counter in d[0] via 32-bit fetch_add
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; _Atomic uint16_t w[4]; _Atomic uint8_t b[8]; } u;
#define CK(c) do { if (!(c)) { fprintf(stderr, "BUG line %d\n", __LINE__); abort(); } } while (0)
#define N 40
static void *A(void *a) { for (int i = 0; i < N; i++) { atomic_fetch_add(&u.d[0], 1); uint64_t q = atomic_load(&u.q); CK((q >> 56) == 0x5a || (q >> 56) == 0); } return 0; }
static void *B(void *a) { for (int i = 0; i < N; i++) { atomic_store(&u.b[7], 0x5a); CK(atomic_load(&u.b[7]) == 0x5a); atomic_fetch_add(&u.d[0], 1); } return 0; }
static void *C(void *a) { for (int i = 0; i < N; i++) { uint64_t e = atomic_load(&u.q); while (!atomic_compare_exchange_weak(&u.q, &e, e + 1)) ; (void)atomic_load(&u.w[1]); } return 0; }
int main() {
	pthread_t t[3]; pthread_create(&t[0], 0, A, 0); pthread_create(&t[1], 0, B, 0); pthread_create(&t[2], 0, C, 0);
	for (int i = 0; i < 3; i++) pthread_join(t[i], 0);
	uint64_t q = atomic_load(&u.q);
	CK((uint32_t)q == 3 * N); CK((q >> 56) == 0x5a);
	return 0;
}
