// A 32-bit atomic load of the upper half of a 64-bit atomic keeps returning the value
// it saw first: later 64-bit stores are invisible to it.
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <assert.h>
#include <stdatomic.h>
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; } u;
void *thr(void *a){ return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
  for (uint64_t i = 1; i <= 3; i++) {
    atomic_store(&u.q, (i << 32) | 7);
    uint32_t hi = atomic_load(&u.d[1]);
    if (hi != i) { fprintf(stderr, "BUG: stored hi=%llu, 32-bit load of the upper half returned %u\n", (unsigned long long)i, hi); abort(); }
  }
  return 0; }
