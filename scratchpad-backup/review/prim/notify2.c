#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int tokens; int got;
/* one signal, one token: with a single pthread_cond_wait (no loop) two waiters cannot both return unless spurious */
void *w(void *a){ pthread_mutex_lock(&m); if(!tokens) pthread_cond_wait(&c,&m); got++; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b;
 pthread_create(&a,0,w,0); pthread_create(&b,0,w,0);
 pthread_mutex_lock(&m); pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 pthread_join(a,0); pthread_join(b,0); return 0; }
