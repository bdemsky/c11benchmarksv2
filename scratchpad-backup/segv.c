#include <pthread.h>
#include <assert.h>
#include <stdatomic.h>
atomic_int x; int y;
void *f(void*p){ y = 1; atomic_store_explicit(&x,1,memory_order_release); return 0;}
int main(int c, char**v){pthread_t t; pthread_create(&t,0,f,0); if (atomic_load_explicit(&x,memory_order_relaxed)) { if (c>1) assert(y==1); else *(volatile int*)(long)(y-1) = 1; } pthread_join(t,0); return 0;}
