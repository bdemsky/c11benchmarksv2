/* Like pass-alloca-init-call.c, with the atomic accesses in the same
 * function as the stack atomic: atomic_init's plain store must reach the
 * runtime, or the second iteration's fetch_add reads the first's 1. */
// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
void *thr(void *a){ return 0; }
int main(){
  pthread_t t; pthread_create(&t,0,thr,0);
  for (int i=0;i<2;i++){
    atomic_int x;
    atomic_init(&x, 0);
    atomic_fetch_add(&x,1);
    int v = atomic_load(&x);
    assert(v==1);
  }
  pthread_join(t,0);
  return 0;
}
