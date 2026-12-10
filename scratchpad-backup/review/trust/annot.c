#include <pthread.h>
#include <stdatomic.h>
atomic_int flag, x, y;
pthread_t tv, tt, tu, tw;
void *V(void *a){ atomic_store(&y,2); atomic_store(&y,3); return 0;}
void *T(void *a){ while (atomic_load(&flag) != 1) ; pthread_join(tu,0); int r=atomic_load(&y); return (void*)(long)r;}
void *U(void *a){ return (void*)(long)atomic_load(&x);}
void *W(void *a){ atomic_store(&x,1); return 0;}
int main(){
  atomic_store(&flag,1);
  pthread_create(&tv,0,V,0); pthread_create(&tt,0,T,0); pthread_create(&tu,0,U,0); pthread_create(&tw,0,W,0);
  pthread_join(tv,0); pthread_join(tt,0); pthread_join(tw,0); return 0;}
