#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
atomic_int c; int data;
void *A(void *a){
  for (;;) {
    if (atomic_fetch_add(&c,1) == 0) break;
    atomic_fetch_sub(&c,1);
  }
  data++;
  atomic_fetch_sub(&c,1);
  return 0;
}
int main(){
  pthread_t a,b;
  pthread_create(&a,0,A,0); pthread_create(&b,0,A,0);
  pthread_join(a,0); pthread_join(b,0);
  assert(data==2);
  return 0;
}
