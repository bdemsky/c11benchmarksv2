/* At -O2 the loop in reinit() is vectorised: atomic_init's plain stores
 * become 16-byte vector stores.  CDSPass instrumented accesses of 1, 2, 4
 * and 8 bytes only, so the runtime never saw them and the atomic load of
 * arr[5] read the earlier atomic store (1) instead of 105.  Wider and
 * odd-sized plain accesses are now reported in 8/4/2/1-byte chunks. */
// CFLAGS: -O2
// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
#define N 64
atomic_int arr[N];
int plain[N];
void *thr(void *a){ return 0; }
__attribute__((noinline)) void reinit(atomic_int *p, int n){ for (int i=0;i<n;i++) atomic_init(&p[i], i+100); }
__attribute__((noinline)) void fill(int *p, int n){ for (int i=0;i<n;i++) p[i] = i; }
int main(){
  pthread_t t;
  atomic_store(&arr[5], 1);
  pthread_create(&t,0,thr,0);
  reinit(arr, N);
  fill(plain, N);
  int v = atomic_load(&arr[5]);
  assert(v==105);
  pthread_join(t,0);
  return 0;
}
