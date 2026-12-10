#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
#include <stdio.h>
struct S { atomic_int a; };
void *thr(void *a){ return 0; }
__attribute__((noinline)) void init(struct S *p){ atomic_init(&p->a, 0); }
__attribute__((noinline)) void use(struct S *p){ atomic_fetch_add(&p->a, 1); int v = atomic_load(&p->a); printf("v=%d\n", v); assert(v==1); }
struct S g;
int main(){
  pthread_t t; pthread_create(&t,0,thr,0);
  for (int i=0;i<2;i++){ init(&g); use(&g); }
  pthread_join(t,0);
  return 0;
}
