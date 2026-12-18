#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
atomic_int x;
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){ pthread_t p; pthread_create(&p,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(p,0); return v?3:0;}
