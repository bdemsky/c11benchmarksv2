// 2 consumers, 1 producer, signal x2; correct
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int items, got;
void *cons(void *a){ pthread_mutex_lock(&m); while(items==0) pthread_cond_wait(&c,&m); items--; got++; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,cons,0); pthread_create(&b,0,cons,0);
 for (int i=0;i<2;i++){ pthread_mutex_lock(&m); items++; pthread_cond_signal(&c); pthread_mutex_unlock(&m); }
 pthread_join(a,0); pthread_join(b,0); assert(got==2); return 0; }
