#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x;
void *t(void *a){ atomic_store(&x,1); assert(0); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0); pthread_exit(0); }
