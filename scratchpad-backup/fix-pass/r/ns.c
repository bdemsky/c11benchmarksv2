/* An outer loop whose iterations write (CASes on x) around an inner spin
 * loop.  Both were marked as spin loops, but the runtime keeps one "the
 * iteration wrote" flag per thread: the inner loop's cds_spin_start
 * cleared the outer iteration's flag, so the outer backedge blocked even
 * after a successful CAS, and -g missed the assertion failure (x == 2
 * after two iterations) that GenMC reports.  CDSPass now marks only the
 * innermost such loop. */
// EXPECT: -g => TruSt: buggy executions: [1-9]
// EXPECT: -g => Assertion|assertion
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
atomic_int x, y, z;
void *A(void *a){
  for (;;) {
    int e = 0;
    if (!atomic_compare_exchange_strong(&x, &e, 1)) { e = 1; atomic_compare_exchange_strong(&x, &e, 2); }
    while (!atomic_load(&y)) ;
    if (atomic_load(&z)) break;
  }
  assert(atomic_load(&x) != 2);
  return 0;
}
void *B(void *a){ atomic_store(&y,1); return 0; }
void *C(void *a){ atomic_store(&z,1); return 0; }
int main(){
  pthread_t a,b,c;
  pthread_create(&a,0,A,0); pthread_create(&b,0,B,0); pthread_create(&c,0,C,0);
  pthread_join(a,0); pthread_join(b,0); pthread_join(c,0);
  return 0;
}
