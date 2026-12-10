/* atomic_init on a stack atomic is a plain store.  CDSPass skipped plain
 * accesses to stack objects that are not captured, so the runtime never saw
 * the init: in the second iteration x lives in the same slot, and the
 * fetch_add read the first iteration's 1 instead of 0.  Plain stores to a
 * stack object are now kept when it may be accessed atomically (an atomic
 * or volatile access, or a pointer passed to a call: here bump(), which
 * does not capture it). */
// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
__attribute__((noinline)) int bump(atomic_int *p){ return atomic_fetch_add(p,1);}
void *thr(void *a){ return 0; }
int main(){
  pthread_t t; pthread_create(&t,0,thr,0);
  for (int i=0;i<2;i++){
    atomic_int x;
    atomic_init(&x, 0);
    bump(&x);
    int v = atomic_load(&x);
    assert(v==1);
  }
  pthread_join(t,0);
  return 0;
}
