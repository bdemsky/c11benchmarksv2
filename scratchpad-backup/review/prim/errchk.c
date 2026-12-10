#include <pthread.h>
#include <assert.h>
#include <errno.h>
int main(){ pthread_mutex_t m; pthread_mutexattr_t at; pthread_mutexattr_init(&at); pthread_mutexattr_settype(&at, PTHREAD_MUTEX_ERRORCHECK);
 pthread_mutex_init(&m,&at); pthread_mutex_lock(&m); int r = pthread_mutex_lock(&m); assert(r==EDEADLK);
 pthread_mutex_unlock(&m); return 0; }
