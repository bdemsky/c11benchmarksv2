// byte 7 of the word is only ever written with 0x5a; the thread that wrote it must read it back
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; _Atomic uint8_t b[8]; } u;
#ifndef N
#define N 6
#endif
static void *B(void *a) { for (int i = 0; i < N; i++) { atomic_store(&u.b[7], 0x5a); unsigned x = atomic_load(&u.b[7]); if (x != 0x5a) { fprintf(stderr, "BUG i=%d read %x\n", i, x); abort(); }
#ifdef D0
 atomic_fetch_add(&u.d[0], 1);
#endif
 } return 0; }
static void *C(void *a) { for (int i = 0; i < N; i++) {
#ifdef CAS
 uint64_t e = atomic_load(&u.q); while (!atomic_compare_exchange_weak(&u.q, &e, e + 1)) ;
#else
 atomic_fetch_add(&u.q, 1);
#endif
 } return 0; }
int main() {
	pthread_t t[2]; pthread_create(&t[0], 0, B, 0); pthread_create(&t[1], 0, C, 0);
	for (int i = 0; i < 2; i++) pthread_join(t[i], 0);
	return 0;
}
