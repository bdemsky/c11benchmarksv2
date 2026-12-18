#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *t(void *a){ for(int i=1;i<=6;i++) atomic_store_explicit(&x,i,memory_order_relaxed); return 0;}
int main(){ pthread_t p[2]; for(int i=0;i<2;i++) pthread_create(&p[i],0,t,0); int s=0; for(int i=0;i<3;i++) s+=atomic_load_explicit(&x,memory_order_relaxed); for(int i=0;i<2;i++) pthread_join(p[i],0); return 0;}
