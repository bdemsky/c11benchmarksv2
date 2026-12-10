// timed mutex retry with trylock/sleep on two mutexes (dining style back-off)
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
pthread_mutex_t a = PTHREAD_MUTEX_INITIALIZER, b = PTHREAD_MUTEX_INITIALIZER;
void *t1(void *x){ for(;;){ pthread_mutex_lock(&a); if (pthread_mutex_trylock(&b)==0) break; pthread_mutex_unlock(&a); usleep(10);} pthread_mutex_unlock(&b); pthread_mutex_unlock(&a); return 0; }
void *t2(void *x){ for(;;){ pthread_mutex_lock(&b); if (pthread_mutex_trylock(&a)==0) break; pthread_mutex_unlock(&b); usleep(10);} pthread_mutex_unlock(&a); pthread_mutex_unlock(&b); return 0; }
int main(){ pthread_t p,q; pthread_create(&p,0,t1,0); pthread_create(&q,0,t2,0); pthread_join(p,0); pthread_join(q,0); return 0; }
