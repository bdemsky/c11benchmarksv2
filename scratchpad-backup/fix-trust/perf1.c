#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *rd(void *a){ return (void*)(long)atomic_load_explicit(&x, memory_order_relaxed); }
void *wr(void *a){ for (int i=0;i<300;i++) atomic_store_explicit(&x, atomic_load_explicit(&x, memory_order_relaxed)+1, memory_order_relaxed); return 0;}
int main(){ pthread_t a,b; pthread_create(&a,0,rd,0); pthread_create(&b,0,wr,0); pthread_join(a,0); pthread_join(b,0); return 0;}
