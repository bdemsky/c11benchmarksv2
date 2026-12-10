/* A new thread's stack (and TLS) may be a finished thread's.  Only the
 * race shadow was reset there, not the model's write histories, so the new
 * thread's atomic local, initialized by a plain store, could read the
 * finished thread's atomic stores to the same address (about 2 in 3
 * executions). */
// EXPECT: -x300 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <assert.h>
#include <sched.h>
atomic_int *volatile pub;
__attribute__((noinline)) void use(atomic_int *p, int a){
  int v = atomic_load(p);
  if (v != a) { fprintf(stderr, "STALE read %d expected %d at %p\n", v, a, p); assert(0);}
  atomic_store(p, a+100);
  atomic_fetch_add(p, 1);
}
void *t(void *a){
  int n = (int)(long)a;
  atomic_int loc;
  *(volatile int*)&loc = n;     /* plain init */
  pub = &loc;
  use(&loc, n);
  return 0; }
int main(){ pthread_t a;
  for (int i=0;i<6;i++){ pthread_create(&a,0,t,(void*)(long)(i*10)); sched_yield();sched_yield();} return 0; }
