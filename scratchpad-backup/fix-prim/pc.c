#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int q, done;
void *cons(void *a){ pthread_mutex_lock(&m); while(q==0) pthread_cond_wait(&c,&m); q--; pthread_mutex_unlock(&m); return 0; }
void *prod(void *a){ pthread_mutex_lock(&m); q++; pthread_cond_signal(&c); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b,d,e;
 pthread_create(&a,0,cons,0); pthread_create(&b,0,cons,0); pthread_create(&d,0,prod,0); pthread_create(&e,0,prod,0);
 pthread_join(a,0); pthread_join(b,0); pthread_join(d,0); pthread_join(e,0); assert(q==0); return 0; }
