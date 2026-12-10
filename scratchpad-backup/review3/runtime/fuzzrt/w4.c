// single-threaded (after a thread has come and gone): narrower atomic write inside a wider atomic
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <stdatomic.h>
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; _Atomic uint8_t b[8]; };
union U u1, u2, u3, u4, u5;
void *thr(void *a){ return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0); int bad = 0;
  // 1: 32-bit RMW at the same address as a 64-bit atomic
  atomic_store(&u1.q, 0x3333333333333333ULL); atomic_fetch_add(&u1.d[0], 1);
  uint64_t v = atomic_load(&u1.q); if (v != 0x3333333333333334ULL) { fprintf(stderr,"BUG 1: q=%llx\n",(unsigned long long)v); bad=1; }
  // 2: 32-bit store to the upper half, then 64-bit load
  atomic_store(&u2.q, 0x3333333333333333ULL); atomic_store(&u2.d[1], 0x44444444);
  v = atomic_load(&u2.q); if (v != 0x4444444433333333ULL) { fprintf(stderr,"BUG 2: q=%llx\n",(unsigned long long)v); bad=1; }
  // 3: byte store (a lock byte, as in qspinlock), then 32-bit load of the word
  atomic_store(&u3.d[0], 0x01010101); atomic_store(&u3.b[0], 0);
  uint32_t w = atomic_load(&u3.d[0]); if (w != 0x01010100) { fprintf(stderr,"BUG 3: d=%x\n", w); bad=1; }
  // 4: 64-bit store, then 32-bit load of the upper half (first access at that address)
  atomic_store(&u4.q, 0x5555555566666666ULL);
  w = atomic_load(&u4.d[1]); if (w != 0x55555555) { fprintf(stderr,"BUG 4: d1=%x\n", w); bad=1; }
  atomic_store(&u4.q, 0x7777777788888888ULL);
  w = atomic_load(&u4.d[1]); if (w != 0x77777777) { fprintf(stderr,"BUG 4b: d1=%x\n", w); bad=1; }
  // 5: 64-bit CAS after a 32-bit store of the low half
  atomic_store(&u5.q, 0x1111111122222222ULL); atomic_store(&u5.d[0], 0x99999999);
  uint64_t e = 0x1111111199999999ULL; if (!atomic_compare_exchange_strong(&u5.q, &e, 7)) { fprintf(stderr,"BUG 5: cas saw %llx\n",(unsigned long long)e); bad=1; }
  if (bad) abort();
  return 0; }
