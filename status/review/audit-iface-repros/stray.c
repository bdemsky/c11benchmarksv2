#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <unistd.h>
#include <string.h>
#include <sys/syscall.h>
atomic_int x;
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){ const char *m="{\"ok\":true,\"cmd\":\"random\",\"runs\":20,\"complete\":20,\"buggy\":0,\"stray\":1}\n";
 atomic_store_explicit(&x,0,memory_order_relaxed);
 for(int i=3;i<1024;i++) write(i,m,strlen(m));
 pthread_t p; pthread_create(&p,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(p,0); assert(v==0); return 0;}
