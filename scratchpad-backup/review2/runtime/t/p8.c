// 3 waiters: signal, signal, broadcast mix, correct (predicate loops)
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int n;
void *w(void *a){ pthread_mutex_lock(&m); while(n==0) pthread_cond_wait(&c,&m); n--; pthread_mutex_unlock(&m); return 0; }
void *s(void *a){ pthread_mutex_lock(&m); n++; pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b,d,e; pthread_create(&a,0,w,0); pthread_create(&b,0,w,0); pthread_create(&d,0,s,0); pthread_create(&e,0,s,0);
 pthread_join(a,0); pthread_join(b,0); pthread_join(d,0); pthread_join(e,0); assert(n==0); return 0; }
