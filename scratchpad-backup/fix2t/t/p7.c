// handoff with 2 condvars ping-pong; correct
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c1 = PTHREAD_COND_INITIALIZER, c2 = PTHREAD_COND_INITIALIZER;
int turn;
void *w(void *a){ pthread_mutex_lock(&m); while(turn!=1) pthread_cond_wait(&c1,&m); turn=2; pthread_cond_signal(&c2); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,w,0);
 pthread_mutex_lock(&m); turn=1; pthread_cond_signal(&c1); while(turn!=2) pthread_cond_wait(&c2,&m); pthread_mutex_unlock(&m);
 pthread_join(a,0); return 0; }
