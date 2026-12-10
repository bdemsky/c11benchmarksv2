/* A lock zero-net-effect loop that leaves only from its header, before
 * the lock: every path from the unlock goes round again, so CDSPass blocks
 * failing iterations before the unlock, as GenMC does (see also
 * pass-lockzne-exit.c, where the block must go on the backedge).  The
 * waiter must still see B's store and reach the assert. */
// EXPECT: -g => Program has hit assertion
// EXPECT: -g -v1 => TruSt: complete executions: 0
// EXPECT: -x20 => Program has hit assertion
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
atomic_int stop;
void *A(void *a){
  for (;;) {
    if (atomic_load(&stop)) break;
    pthread_mutex_lock(&m);
    pthread_mutex_unlock(&m);
  }
  return 0;
}
void *B(void *a){ atomic_store(&stop, 1); return 0; }
int main(){
  pthread_t a,b;
  pthread_create(&a,0,A,0); pthread_create(&b,0,B,0);
  pthread_join(a,0); pthread_join(b,0);
  assert(0);
  return 0;
}
