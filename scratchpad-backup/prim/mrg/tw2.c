// periodic worker with atomic stop flag, no signal at shutdown
#include <pthread.h>
#include <stdatomic.h>
#include <time.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
atomic_int stop;
void *cw(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=1;
	pthread_mutex_lock(&m); while(!atomic_load(&stop)) pthread_cond_timedwait(&c,&m,&ts);
	pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a;
	pthread_create(&a,0,cw,0);
	atomic_store(&stop, 1);
	pthread_join(a,0); return 0; }
