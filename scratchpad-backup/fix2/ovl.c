#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
union U { _Atomic uint64_t w; _Atomic uint32_t h[2]; } u;
void *t(void *a){ atomic_store(&u.w, 0x100000002ULL); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0); pthread_join(a,0);
  uint32_t v = atomic_load(&u.h[1]); printf("%u\n", v); return 0; }
