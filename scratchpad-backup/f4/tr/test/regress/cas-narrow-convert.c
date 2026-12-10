/* A 4-byte atomic in the last 4 bytes of a page (the next page
 * PROT_NONE), initialised plainly, whose first atomic access is a CAS
 * with distinct success and failure orders.  That CAS read carried no
 * access size, so converting the plain store read 8 bytes and faulted in
 * the model. */
// EXPECT: -x 50 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
#include <sys/mman.h>
#include <stdio.h>
atomic_int *lk;
void *t(void *a){
  int e = 0;
#ifdef LOADFIRST
  (void)atomic_load(lk);
#endif
  if (atomic_compare_exchange_strong(lk,&e,1)) atomic_store(lk,0);
  return 0; }
int main(){ pthread_t a,b;
  char *p = mmap(0, 8192, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
  mprotect(p+4096, 4096, PROT_NONE);
  lk = (atomic_int *)(p + 4096 - 4);
  *(int*)lk = 0;
  pthread_create(&a,0,t,0); pthread_create(&b,0,t,0);
  pthread_join(a,0); pthread_join(b,0); return 0; }
