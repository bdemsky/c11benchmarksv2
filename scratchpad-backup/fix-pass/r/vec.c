#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
#include <stdio.h>
struct S { atomic_long a, b; } s;
void *thr(void *a){ return 0; }
__attribute__((noinline)) void reinit(struct S *p, long *q){ atomic_init(&p->a, q[0]); atomic_init(&p->b, q[1]); }
int main(){
  pthread_t t; pthread_create(&t,0,thr,0);
  atomic_store(&s.a, 1); atomic_store(&s.b, 1);
  long q[2]={5,7}; reinit(&s, q);
  long v = atomic_load(&s.a);
  printf("v=%ld\n", v);
  assert(v==5);
  pthread_join(t,0);
  return 0;
}
