// rwlock: 2 readers, 1 writer; correct
#include <pthread.h>
#include <assert.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int v1, v2;
void *rd(void *a){ pthread_rwlock_rdlock(&rw); assert(v1==v2); pthread_rwlock_unlock(&rw); return 0; }
void *wr(void *a){ pthread_rwlock_wrlock(&rw); v1++; v2++; pthread_rwlock_unlock(&rw); return 0; }
int main(){ pthread_t a,b,d; pthread_create(&a,0,rd,0); pthread_create(&b,0,wr,0); pthread_create(&d,0,rd,0);
 pthread_join(a,0); pthread_join(b,0); pthread_join(d,0); assert(v1==1); return 0; }
