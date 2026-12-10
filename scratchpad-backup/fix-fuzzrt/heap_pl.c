// heap reuse after free: block whose atomic was last written plainly
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <sched.h>
void *last; __attribute__((noinline)) void pw(int *p, int v){ *p = v; }
void *t(void *a){
  int n = (int)(long)a;
  for (int i=0;i<n;i++) sched_yield();
  atomic_int *p = malloc(4000);
  if (n && getenv("SHOWADDR")) fprintf(stderr, "T%d got %p (T0 had %p)\n", n, p, last);
  pw((int*)p, n);                // constructor-style plain init
  int v = atomic_load(p);
  if (v != n) { fprintf(stderr, "STALE read %d expected %d at %p\n", v, n, p); abort(); }
  atomic_store(p, n+100);
#ifdef PLAINLAST
  pw((int*)p, -1);               // destructor-style plain write (poisoning)
#endif
  if (!n) last = p;
  free(p);
  return 0; }
int main(){ pthread_t a, b;
  pthread_create(&a,0,t,(void*)(long)(0)); pthread_create(&b,0,t,(void*)(long)(6));
  pthread_join(b,0); pthread_join(a,0); return 0; }
