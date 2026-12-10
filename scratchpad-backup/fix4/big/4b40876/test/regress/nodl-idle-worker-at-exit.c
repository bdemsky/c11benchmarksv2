// EXPECT: -g => TruSt: buggy executions: 0
/* not deadlocks: */
/* a detached worker parked in cond_wait when main returns */
#include <pthread.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int work;
void *w(void *a){ pthread_mutex_lock(&m); while(!work) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,w,0); pthread_detach(a); return 0; }
