// -m: a plain store converted after its thread's action at that clock was collected
// loses its happens-before, and a reader that is after it reads an older atomic store
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x;
atomic_int pad;
void *u(void *a){ atomic_store(&x, 1); return 0; }
void *v(void *a){
  for (int i = 0; i < 4; i++) atomic_fetch_add(&pad, 1);   // let collectActions run
  assert(atomic_load(&x) == 5);
  return 0; }
int main(){ pthread_t a, b;
  pthread_create(&a, 0, u, 0); pthread_join(a, 0);
  *(int *)&x = 5;                 // plain store, after U's store (joined)
  pthread_create(&b, 0, v, 0); pthread_join(b, 0);
  return 0; }
