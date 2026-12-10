/* An outer loop without atomic writes around an inner spin loop: both stay
 * marked (the inner loop's cds_spin_start cannot hide a write of the outer
 * iteration, as it has none), so -g blocks both loops and terminates with
 * GenMC's count: 1 complete execution. */
// EXPECT: -g -v1 => TruSt: complete executions: 1$
// EXPECT: -g => TruSt: buggy executions: 0
#include <stdatomic.h>
#include <pthread.h>
atomic_int y, z;
void *A(void *a){
  for (;;) {
    while (!atomic_load(&y)) ;
    if (atomic_load(&z)) break;
  }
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
