#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <signal.h>
atomic_int x;
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){ pthread_t p; pthread_create(&p,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(p,0); if(v){ volatile int *q=(int*)(long)(v-1); *q=5;} return 0;}
