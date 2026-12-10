#include <pthread.h>
#include <stdatomic.h>
atomic_long a[64];
void *t(void *x){ long id=(long)x; for(int i=0;i<100000;i++){ atomic_fetch_add_explicit(&a[i&63],1,memory_order_relaxed); atomic_store_explicit(&a[(i+id)&63], i, memory_order_release); (void)atomic_load_explicit(&a[(i*7)&63], memory_order_acquire);} return 0; }
int main(){ pthread_t x,y; pthread_create(&x,0,t,(void*)1); pthread_create(&y,0,t,(void*)2); pthread_join(x,0); pthread_join(y,0); return 0; }
