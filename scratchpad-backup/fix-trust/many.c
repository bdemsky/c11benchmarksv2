#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *w(void *a){ atomic_store(&x,1); return 0;}
int main(){ pthread_t t[70]; for(int i=0;i<70;i++) pthread_create(&t[i],0,w,0); for(int i=0;i<70;i++) pthread_join(t[i],0); return 0;}
