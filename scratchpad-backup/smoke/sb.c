#include <stdio.h>
#include <stdint.h>
#include <pthread.h>
uint32_t cds_atomic_load32(void *obj, int idx, const char *pos);
void cds_atomic_store32(void *obj, uint32_t v, int idx, const char *pos);
void cds_atomic_init32(void *obj, uint32_t v, const char *pos);
void cds_store32(void *addr);
void cds_load32(void *addr);
#define RLX 0
uint32_t x, y; int r1, r2;
int plain;
static void *t1(void *a) { cds_atomic_store32(&x,1,RLX,"t1"); r1 = cds_atomic_load32(&y,RLX,"t1");  return 0; }
static void *t2(void *a) { cds_atomic_store32(&y,1,RLX,"t2"); r2 = cds_atomic_load32(&x,RLX,"t2");  return 0; }
int main(int argc, char **argv) {
  pthread_t a, b;
  cds_atomic_init32(&x,0,"m"); cds_atomic_init32(&y,0,"m");
  pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0);
  pthread_join(a,0); pthread_join(b,0);
  printf("r1=%d r2=%d\n", r1, r2);
  return 0;
}
