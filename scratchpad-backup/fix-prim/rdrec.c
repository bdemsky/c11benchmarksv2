#include <pthread.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int x;
void *t(void *a){ pthread_rwlock_rdlock(&rw); pthread_rwlock_rdlock(&rw); int v=x; pthread_rwlock_unlock(&rw); pthread_rwlock_unlock(&rw); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0); pthread_join(a,0); return 0; }
