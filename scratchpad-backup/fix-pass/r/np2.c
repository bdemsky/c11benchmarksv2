#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
atomic_int y, z;
void *A(void *a){
  for (;;) {
    while (!atomic_load(&y)) ;
    if (atomic_load(&z)) break;
  }
  return 0;
}
void *B(void *a){ atomic_store(&y,1); return 0; }
void *C(void *a){ atomic_store(&z,1); return 0; }
int main(){
  pthread_t a,b,c;
  pthread_create(&a,0,A,0); pthread_create(&b,0,B,0); pthread_create(&c,0,C,0);
  pthread_join(a,0); pthread_join(b,0); pthread_join(c,0);
  return 0;
}
