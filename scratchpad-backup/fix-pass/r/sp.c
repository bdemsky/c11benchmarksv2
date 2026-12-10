#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m1 = PTHREAD_MUTEX_INITIALIZER, m2 = PTHREAD_MUTEX_INITIALIZER;
pthread_mutex_t *gm = &m1;
atomic_int stop, wrong;
void *A(void *a){
  for (;;) {
    if (atomic_load(&stop)) break;
    pthread_mutex_lock(__atomic_load_n(&gm, __ATOMIC_SEQ_CST));
    pthread_mutex_unlock(__atomic_load_n(&gm, __ATOMIC_SEQ_CST));
  }
  return 0;
}
void *B(void *a){ __atomic_store_n(&gm, &m2, __ATOMIC_SEQ_CST); atomic_store(&stop, 1); return 0; }
int main(){
  pthread_t a,b;
  pthread_create(&a,0,A,0); pthread_create(&b,0,B,0);
  pthread_join(a,0); pthread_join(b,0);
  pthread_mutex_lock(&m1);
  return 0;
}
