#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
#include <stdio.h>
__attribute__((noinline)) int bump(atomic_int *p){ return atomic_fetch_add(p,1);}
void *thr(void *a){ return 0; }
int main(){
  pthread_t t; pthread_create(&t,0,thr,0);
  for (int i=0;i<2;i++){
    atomic_int x;
    atomic_init(&x, 0);
    bump(&x);
    int v = atomic_load(&x);
    printf("iter %d v=%d\n", i, v);
    assert(v==1);
  }
  pthread_join(t,0);
  return 0;
}
