/* Atomic accesses of different widths to overlapping bytes (review round
 * 3, finding 7; T10's fix covered only the first access).  The model kept
 * a write history per address, so a narrow access inside a wider atomic,
 * or a wide access after a narrow store into it, read a stale value.  Now
 * a width mismatch forgets the overlapping histories and converts the
 * memory contents, which the model updates when it executes a write. */
// EXPECT: -x 50 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; _Atomic uint16_t w[4]; _Atomic uint8_t b[8]; };
union U u1, u2, u3, u4, u5, u6, s;
atomic_int go;
void *nop(void *a) { return 0; }
void *wr(void *a) {
	atomic_store(&s.q, 0x2222222222222222ULL);
	atomic_store(&s.q, 0x3333333333333333ULL);
	atomic_store(&go, 1);
	return 0;
}
void *rd(void *a) {
	uint32_t lo = atomic_load(&s.d[0]);
	assert(lo == 0x11111111u || lo == 0x22222222u || lo == 0x33333333u);
	uint8_t b = atomic_load(&s.b[5]);
	assert(b == 0x11 || b == 0x22 || b == 0x33);
	if (atomic_load(&go)) {	/* synchronised with the last store */
		assert(atomic_load(&s.d[1]) == 0x33333333u);
		assert(atomic_load(&s.b[3]) == 0x33);
		assert(atomic_load(&s.q) == 0x3333333333333333ULL);
		assert(atomic_fetch_add(&s.d[0], 0) == 0x33333333u);
	}
	return 0;
}
int main() {
	pthread_t t[3];
	pthread_create(&t[0], 0, nop, 0);
	pthread_join(t[0], 0);
	/* 32-bit RMW at the base of a 64-bit atomic */
	atomic_store(&u1.q, 0x3333333333333333ULL); atomic_fetch_add(&u1.d[0], 1);
	assert(atomic_load(&u1.q) == 0x3333333333333334ULL);
	/* 32-bit store to the upper half, then a 64-bit load */
	atomic_store(&u2.q, 0x3333333333333333ULL); atomic_store(&u2.d[1], 0x44444444);
	assert(atomic_load(&u2.q) == 0x4444444433333333ULL);
	/* byte store, then a 32-bit load of the word */
	atomic_store(&u3.d[0], 0x01010101); atomic_store(&u3.b[0], 0);
	assert(atomic_load(&u3.d[0]) == 0x01010100);
	/* 64-bit stores, 32-bit loads of the upper half */
	for (uint64_t i = 1; i <= 3; i++) {
		atomic_store(&u4.q, (i << 32) | 7);
		assert(atomic_load(&u4.d[1]) == i);
	}
	/* 64-bit CAS after a 32-bit store of the low half */
	atomic_store(&u5.q, 0x1111111122222222ULL); atomic_store(&u5.d[0], 0x99999999);
	uint64_t e = 0x1111111199999999ULL;
	assert(atomic_compare_exchange_strong(&u5.q, &e, 7));
	/* misaligned overlap */
	atomic_store(&u6.d[0], 0xaaaaaaaa); atomic_store(&u6.d[1], 0xbbbbbbbb);
	assert(atomic_load(&u6.w[1]) == 0xaaaa && atomic_load(&u6.w[2]) == 0xbbbb);
	/* across threads */
	memset((void *)&s, 0x11, sizeof s);
	pthread_create(&t[0], 0, wr, 0); pthread_create(&t[1], 0, rd, 0); pthread_create(&t[2], 0, rd, 0);
	for (int i = 0; i < 3; i++)
		pthread_join(t[i], 0);
	assert(atomic_load(&s.d[1]) == 0x33333333u);
	return 0;
}
