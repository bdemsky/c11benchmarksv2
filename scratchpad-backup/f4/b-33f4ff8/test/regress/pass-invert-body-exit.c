/* CDSPass's loop inversion (invertConstEntryLoop) sends the preheader of
 * `while (!ok) ...` straight to the body.  It used to accept a loop whose
 * header phi (n) is used after the loop even when the loop also exits from
 * the body (the break): the use was then no longer dominated by its
 * definition, the IR was invalid, and f() returned garbage (7 from the
 * body's load instead of the entry value 0).  The same shape crashed clang
 * on SQLite's fts5 code.  The pass now verifies the functions it changes,
 * so a regression fails the compile. */
// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
atomic_int x, y, z;
__attribute__((noinline)) int f(void){
  int ok = 0, n = 0;
  while (!ok) {
    if (atomic_load(&y)) break;
    n = atomic_load(&z);
    ok = atomic_load(&x);
  }
  return n;
}
void *B(void *a){ return 0; }
int main(){
  pthread_t b;
  pthread_create(&b,0,B,0);
  atomic_store(&y, 1); atomic_store(&z, 7);
  int n = f();
  assert(n == 0);
  pthread_join(b,0);
  return 0;
}
