// mixed-width atomics: no value may appear that no execution could produce
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <stdatomic.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; _Atomic uint8_t b[8]; _Atomic uint16_t w[4]; };
union U u; union U *h; atomic_int go;
// writer: plain init 0x1111111111111111 (main, before create); then atomic 64-bit stores of 0x22.. and 0x33..
void *wr(void *a){ union U *p=a; atomic_store(&p->q, 0x2222222222222222ULL); atomic_store(&p->q, 0x3333333333333333ULL); atomic_store(&go,1); return 0; }
void *rd(void *a){ union U *p=a;
  uint32_t lo = atomic_load(&p->d[0]); if (lo!=0x11111111u && lo!=0x22222222u && lo!=0x33333333u) BUG("lo=%x\n", lo);
  uint8_t b = atomic_load(&p->b[5]); if (b!=0x11 && b!=0x22 && b!=0x33) BUG("b=%x\n", b);
  uint16_t w = atomic_load(&p->w[1]); if (w!=0x1111 && w!=0x2222 && w!=0x3333) BUG("w=%x\n", w);
  if (atomic_load(&go)) { // synchronised with the last store: must see 0x33 everywhere
    uint32_t hi = atomic_load(&p->d[1]); if (hi!=0x33333333u) BUG("stale hi=%x after sync\n", hi);
    uint8_t b2 = atomic_load(&p->b[3]); if (b2!=0x33) BUG("stale b=%x after sync\n", b2);
    uint64_t q = atomic_load(&p->q); if (q!=0x3333333333333333ULL) BUG("stale q=%llx after sync\n", (unsigned long long)q);
    uint32_t old = atomic_fetch_add(&p->d[0], 0); if (old!=0x33333333u) BUG("stale rmw old=%x after sync\n", old);
    uint8_t e = 0x33; if (!atomic_compare_exchange_strong(&p->b[7], &e, 0x33)) BUG("cas byte saw %x\n", e);
  }
  return 0; }
int main(){ pthread_t t[3];
  for (int k=0;k<2;k++){ union U *p = k ? (h = malloc(sizeof *h)) : &u;
    atomic_store(&go,0);
    memset(p, 0x11, sizeof *p);
    pthread_create(&t[0],0,wr,p); pthread_create(&t[1],0,rd,p); pthread_create(&t[2],0,rd,p);
    for (int i=0;i<3;i++) pthread_join(t[i],0);
    if (atomic_load(&p->d[1]) != 0x33333333u) BUG("main hi\n");
    if (k) free(p); }
  return 0; }
