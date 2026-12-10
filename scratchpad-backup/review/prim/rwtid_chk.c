#define CHK 1
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
pthread_rwlock_t rw; atomic_int x; atomic_int y;
void *ca(void *a){ return 0; }
void *cb(void *a){ pthread_rwlock_rdlock(&rw); pthread_rwlock_unlock(&rw); atomic_store(&x,1); return 0; }
void *A(void *a){ pthread_t c; int v = atomic_load(&x); pthread_create(&c,0,ca,0); pthread_join(c,0); atomic_store(&y, v+1); return 0; }
void *B(void *a){ pthread_t c; pthread_create(&c,0,cb,0); pthread_join(c,0); return 0; }
int main(){ pthread_t a,b; pthread_rwlock_init(&rw,0);
 pthread_create(&a,0,A,0); pthread_create(&b,0,B,0);
 pthread_join(a,0); pthread_join(b,0);
#ifdef CHK
 assert(atomic_load(&y) != 2);
#endif
 return 0; }
