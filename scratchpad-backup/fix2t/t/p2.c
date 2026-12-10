// broadcast, 2 waiters; correct
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int go;
void *w(void *a){ pthread_mutex_lock(&m); while(!go) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,w,0); pthread_create(&b,0,w,0);
 pthread_mutex_lock(&m); go=1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m);
 pthread_join(a,0); pthread_join(b,0); return 0; }
