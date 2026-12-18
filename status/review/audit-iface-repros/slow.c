#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <stdlib.h>
atomic_int x;
static unsigned long spin(unsigned long n){ unsigned long s=0; for(unsigned long i=0;i<n;i++){ s+=i*i^(s>>3);} return s;}
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){ pthread_t p; pthread_create(&p,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(p,0);
 char *e=getenv("SLOWN"); unsigned long n=e?strtoul(e,0,10):0; if(spin(n)==42) return 3; assert(v==0); return 0;}
