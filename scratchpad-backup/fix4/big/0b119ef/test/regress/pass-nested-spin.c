/* An outer loop whose iterations write (CASes on x) around an inner spin
 * loop.  Both are spin loops.  With one per-thread "the iteration wrote"
 * flag (cds_spin_start/cds_spin_block), the inner loop's start cleared the
 * outer iteration's flag, so the outer backedge blocked even after a
 * successful CAS, and -g missed the assertion failure (x == 2 after two
 * iterations) that GenMC reports, claiming a complete exploration.  Each
 * marked loop now has its own write counter (cds_spin_begin's result,
 * passed to cds_spin_end). */
// EXPECT: -g => TruSt: buggy executions: [1-9]
// EXPECT: -g => Program has hit assertion
// EXPECT: -x200 => Program has hit assertion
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
void *B(void *a){ atomic_store(&y,1); atomic_store(&z,1); return 0; }
int main(){
  pthread_t a,b;
  pthread_create(&a,0,A,0); pthread_create(&b,0,B,0);
  pthread_join(a,0); pthread_join(b,0);
  return 0;
}
