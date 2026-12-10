#include <pthread.h>
#include <stdatomic.h>
#include <immintrin.h>
atomic_int flag; atomic_uint lo, hi;
static void *t(void *arg) { while (!atomic_load(&flag)) _mm_pause(); return 0; }
/* clamp: instcombine makes llvm.umin/umax */
unsigned wait_range(void) { unsigned v; do { v = atomic_load(&lo); unsigned h = atomic_load(&hi); v = v > h ? h : v; } while (v == 0); return v; }
int main(void) { pthread_t p; pthread_create(&p, 0, t, 0); atomic_store(&flag, 1); pthread_join(p, 0); return 0; }
