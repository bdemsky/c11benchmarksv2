/* A lock zero-net-effect loop (lock; read; unlock) that exits after the
 * unlock.  CDSPass placed cds_zne_lock before the unlock even though the
 * iteration that reaches it may be the one that leaves the loop: in -g
 * mode thread A then blocked holding m on every iteration, including the
 * one that read done == 1, so -g reported a false deadlock and never
 * reached the assert in main.  The block now goes on the backedge when a
 * loop exit is reachable from the unlock. */
// EXPECT: -g => Program has hit assertion
// EXPECT: -g => TruSt: buggy executions: [1-9]
// EXPECT: -g -v1 => TruSt: complete executions: 0
// EXPECT: -x20 => Program has hit assertion
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
int done; atomic_int fin;
void *A(void *a){
  for (;;) {
    pthread_mutex_lock(&m);
    int d = done;
    pthread_mutex_unlock(&m);
    if (d) break;
  }
  atomic_store(&fin, 1);
  return 0;
}
void *B(void *a){ pthread_mutex_lock(&m); done = 1; pthread_mutex_unlock(&m); return 0; }
int main(){
  pthread_t a,b;
  pthread_create(&a,0,A,0); pthread_create(&b,0,B,0);
  pthread_join(a,0); pthread_join(b,0);
  assert(0);
  return 0;
}
