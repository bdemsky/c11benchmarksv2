/* Heap reuse after free, where the last access to the freed atomic was a
 * plain store (a destructor poisoning the object).  forget_range used to
 * skip bytes whose shadow no longer said "atomic", so the block's next
 * owner could read the previous owner's atomic store (n+100) instead of
 * its own plain initialization. */
// EXPECT: -x300 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <sched.h>
__attribute__((noinline)) void pw(int *p, int v){ *p = v; }
void *t(void *a){
  int n = (int)(long)a;
  for (int i=0;i<n;i++) sched_yield();
  atomic_int *p = malloc(4000);
  pw((int*)p, n);                /* constructor-style plain init */
  int v = atomic_load(p);
  if (v != n) { fprintf(stderr, "STALE read %d expected %d at %p\n", v, n, p); abort(); }
  atomic_store(p, n+100);
  pw((int*)p, -1);               /* destructor-style plain write */
  free(p);
  return 0; }
int main(){ pthread_t a, b;
  pthread_create(&a,0,t,(void*)(long)(0)); pthread_create(&b,0,t,(void*)(long)(6));
  pthread_join(b,0); pthread_join(a,0); return 0; }
