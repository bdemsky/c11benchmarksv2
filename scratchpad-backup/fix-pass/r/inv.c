#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
#include <stdio.h>
atomic_int x, y, z;
__attribute__((noinline)) int f(void){
  int ok = 0, n = 0;
  while (!ok) {
    if (atomic_load(&y)) break;
    n = atomic_load(&z);
    ok = atomic_load(&x);
  }
  return n;
}
void *B(void *a){ return 0; }
int main(){
  pthread_t b;
  pthread_create(&b,0,B,0);
  atomic_store(&y, 1); atomic_store(&z, 7);
  int n = f();
  printf("n=%d\n", n);
  assert(n == 0);
  pthread_join(b,0);
  return 0;
}
