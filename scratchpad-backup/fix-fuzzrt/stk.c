// thread stack reuse with an atomic local shared with a helper
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <assert.h>
void *t(void *a){
  atomic_int loc;
  atomic_store(&loc, (int)(long)a);
  atomic_fetch_add(&loc, 1);
  int v = atomic_load(&loc);
  assert(v == (int)(long)a + 1);
  return 0; }
int main(){ pthread_t a;
  for (int i=0;i<6;i++){ pthread_create(&a,0,t,(void*)(long)(i*10)); pthread_join(a,0);} return 0; }
