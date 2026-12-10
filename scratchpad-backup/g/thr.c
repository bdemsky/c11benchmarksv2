#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *f(void *a) { return 0; }
int main() { pthread_t t[NT]; for (int i=0;i<NT;i++) pthread_create(&t[i],0,f,0); for (int i=0;i<NT;i++) pthread_join(t[i],0); for (int i=0;i<OPS;i++) atomic_store_explicit(&x,i,memory_order_relaxed); return 0; }
