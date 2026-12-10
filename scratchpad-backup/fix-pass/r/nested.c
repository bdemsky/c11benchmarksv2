#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
atomic_int x, y, z;
void *A(void *a){
  for (;;) {
    int e = 0;
    if (!atomic_compare_exchange_strong(&x, &e, 1)) { e = 1; atomic_compare_exchange_strong(&x, &e, 2); }
#ifdef INNER
    while (!atomic_load(&y)) ;
#else
    __VERIFIER_assume(atomic_load(&y));
#endif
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
