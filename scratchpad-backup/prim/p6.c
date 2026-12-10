// rwlock upgrade self-deadlock: bug
#include <pthread.h>
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
void *w(void *a){ pthread_rwlock_rdlock(&rw); pthread_rwlock_wrlock(&rw); pthread_rwlock_unlock(&rw); pthread_rwlock_unlock(&rw); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,w,0); pthread_join(a,0); return 0; }
