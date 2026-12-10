#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
int done; atomic_int fin;
void *A(void *a){
  for (;;) {
    pthread_mutex_lock(&m);
    int d = done;
    pthread_mutex_unlock(&m);
    if (d) break;
  }
  atomic_store(&fin, 1);
  return 0;
}
void *B(void *a){ pthread_mutex_lock(&m); done = 1; pthread_mutex_unlock(&m); return 0; }
int main(){
  pthread_t a,b;
  pthread_create(&a,0,A,0); pthread_create(&b,0,B,0);
  pthread_join(a,0); pthread_join(b,0);
  assert(0);
  return 0;
}
