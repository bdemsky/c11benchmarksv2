#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
atomic_int x, y, z; int sink;
__attribute__((noinline)) int pr(int *p){ return *p; }
void *t(void *a){ atomic_fetch_add(&x,1); int e=0; atomic_compare_exchange_strong(&y,&e,1); atomic_exchange(&z,1); return 0; }
void *t2(void *a){
#ifdef A
 if (atomic_load(&x)==1) sink += pr((int*)&x);
#elif defined(B)
 if (atomic_load(&y)==1) sink += pr((int*)&y);
#else
 if (atomic_load(&z)==1) sink += pr((int*)&z);
#endif
 return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t2,0); pthread_join(a,0); pthread_join(b,0); return 0; }
