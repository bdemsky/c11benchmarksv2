// mixed widths, values checked; a second thread exists so nothing is optimised to single-thread paths
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; _Atomic uint16_t w[4]; _Atomic uint8_t b[8]; } u, v;
struct __attribute__((packed)) P { uint8_t pad; _Atomic uint32_t un; uint8_t pad2[3]; } p;
#define CK(c) do { if (!(c)) { fprintf(stderr, "BUG line %d\n", __LINE__); abort(); } } while (0)
atomic_int turn;
static void *T(void *a) {
	while (atomic_load(&turn) != 1) sched_yield();
	CK(atomic_load(&u.d[1]) == 0x11223344);
	atomic_store(&u.b[7], 0xaa);
	CK(atomic_fetch_add(&u.w[0], 1) == 0x7788);
	atomic_store(&turn, 2);
	return 0;
}
int main() {
	pthread_t t; pthread_create(&t, 0, T, 0);
	atomic_store(&u.q, 0x1122334455667788ULL);
	CK(atomic_load(&u.b[0]) == 0x88);
	CK(atomic_load(&u.w[1]) == 0x5566);
	atomic_store(&turn, 1);
	while (atomic_load(&turn) != 2) sched_yield();
	CK(atomic_load(&u.q) == 0xaa22334455667789ULL);
	uint64_t e = 0xaa22334455667789ULL;
	CK(atomic_compare_exchange_strong(&u.q, &e, 5));
	CK(atomic_exchange(&u.d[0], 7) == 5);
	CK(atomic_load(&u.q) == 7);
	/* unaligned 32-bit atomic overlapping two bytes later accessed as bytes */
	_Atomic uint8_t *pb = (_Atomic uint8_t *)&p;
	atomic_store(&p.un, 0xdeadbeef);
	CK(atomic_load(&pb[1]) == 0xef);
	atomic_store(&pb[4], 0x01);
	CK(atomic_load(&p.un) == 0x01adbeef);
	/* plain memcpy over an atomic, then narrower read */
	uint64_t z = 0x0102030405060708ULL; memcpy(&v, &z, 8);
	CK(atomic_load(&v.d[1]) == 0x01020304);
	atomic_store(&v.w[3], 0xffff);
	CK(atomic_load(&v.q) == 0xffff030405060708ULL);
	pthread_join(t, 0);
	return 0;
}
