#include <genmc.h>
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int b, c;
void *X(void*a){ atomic_store_explicit(&b,1,memory_order_relaxed); atomic_store_explicit(&c,1,memory_order_relaxed); return 0; }
int main(){ pthread_t u;
  pthread_create(&u,0,X,0);
  int r = atomic_load_explicit(&b,memory_order_relaxed);
  if (r != 1) __VERIFIER_assume(0);
  int s = atomic_load_explicit(&c,memory_order_relaxed);
  pthread_join(u,0); return 0; }
