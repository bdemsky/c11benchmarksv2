/* convertNonAtomicStore read 8 bytes whatever the width of the access:
 * the converted store of a 1-, 2- or 4-byte location took in its
 * neighbours, and at the end of a mapped page the read faulted inside the
 * model (a 4-byte atomic in the last bytes of a page, the next page
 * PROT_NONE). */
// EXPECT: -x50 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <sys/mman.h>
#include <assert.h>
#include <stdio.h>
atomic_int *x; atomic_short *y; atomic_char *z;
void *t(void *a){ atomic_fetch_add(x,1); atomic_fetch_add(y,1); atomic_fetch_add(z,1); return 0; }
int main(){
  char *p = mmap(0, 8192, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
  mprotect(p + 4096, 4096, PROT_NONE);
  x = (atomic_int *)(p + 4096 - 4); y = (atomic_short *)(p + 4096 - 8); z = (atomic_char *)(p + 4096 - 9);
  *(int *)x = 5; *(short *)y = 7; *(char *)z = 9; p[4096-10] = 1;
  pthread_t a; pthread_create(&a, 0, t, 0);
  int v = atomic_load(x); short w = atomic_load(y); char c = atomic_load(z);
  pthread_join(a, 0);
  assert(atomic_load(x) == 6 && atomic_load(y) == 8 && atomic_load(z) == 10);
  return 0; }
