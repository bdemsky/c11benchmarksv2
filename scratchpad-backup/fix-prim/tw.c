#include <pthread.h>
#include <assert.h>
#include <errno.h>
#include <time.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int ready;
void *w(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=1;
 pthread_mutex_lock(&m); int r=0; while(!ready && r==0) r=pthread_cond_timedwait(&c,&m,&ts); 
 pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,w,0);
 pthread_mutex_lock(&m); ready=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m); pthread_join(a,0); return 0; }
