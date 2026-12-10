// convertNonAtomicStore cv: plain init by main after it synchronised with a thread's atomic store
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdatomic.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
atomic_int x, flag, y;
void *t1(void *a){ atomic_store(&x, 1); atomic_store(&flag, 1); return 0; }
void *t2(void *a){ if (atomic_load(&y) == 1) { int v = atomic_load(&x); if (v != 2) BUG("x=%d after reader synchronised with main's later plain store\n", v); } return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t1,0); pthread_join(a,0);
  // main has synchronised with t1.  plain store overwrites x
  *(int*)&x = 2;
  for (int i=0;i<5;i++) atomic_fetch_add(&flag,1);   // main's clock moves on
  atomic_store(&y,1);
  pthread_create(&b,0,t2,0);
  pthread_join(b,0);
  int v = atomic_load(&x); if (v != 2) BUG("main x=%d\n", v);
  return 0; }
