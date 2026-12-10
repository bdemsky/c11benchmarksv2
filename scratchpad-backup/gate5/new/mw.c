// wide RMW on a 64-bit word vs narrow RMWs on its halves: no update may be lost
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <assert.h>
#include <stdio.h>
#define N 3
union { _Atomic uint64_t q; _Atomic uint32_t h[2]; } u;
void *A(void *a) { for (int i = 0; i < N; i++) atomic_fetch_add(&u.q, 1); return 0; }
void *B(void *a) { for (int i = 0; i < N; i++) atomic_fetch_add(&u.h[1], 1); return 0; }
void *C(void *a) { for (int i = 0; i < N; i++) { uint32_t o = atomic_load(&u.h[0]); while (!atomic_compare_exchange_weak(&u.h[0], &o, o + 16)); } return 0; }
int main() {
	pthread_t a, b, c; pthread_create(&a, 0, A, 0); pthread_create(&b, 0, B, 0); pthread_create(&c, 0, C, 0);
	pthread_join(a, 0); pthread_join(b, 0); pthread_join(c, 0);
	uint64_t v = atomic_load(&u.q);
	if (v != ((uint64_t)N << 32 | (N + 16 * N))) printf("BUG v=%llx\n", (unsigned long long)v);
	return 0;
}
