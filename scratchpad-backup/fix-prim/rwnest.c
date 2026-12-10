#include <pthread.h>
#include <stdatomic.h>
pthread_rwlock_t rw; atomic_int x; int d;
void *rd(void *a){ pthread_rwlock_rdlock(&rw); int v=d; pthread_rwlock_unlock(&rw); return 0; }
void *mid(void *a){ pthread_t c; atomic_load(&x); pthread_create(&c,0,rd,0); pthread_join(c,0); return 0; }
void *wr(void *a){ atomic_store(&x,1); pthread_rwlock_wrlock(&rw); d++; pthread_rwlock_unlock(&rw); return 0; }
int main(){ pthread_t a,b,c; pthread_rwlock_init(&rw,0);
 pthread_create(&a,0,mid,0); pthread_create(&b,0,mid,0); pthread_create(&c,0,wr,0);
 pthread_join(a,0); pthread_join(b,0); pthread_join(c,0); return 0; }
