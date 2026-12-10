// timedlock polling loop
#include <pthread.h>
#include <stdatomic.h>
#include <time.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; atomic_int stop;
void *cw(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=1;
	while(!atomic_load(&stop)) { if (pthread_mutex_timedlock(&m,&ts)==0) { pthread_mutex_unlock(&m); break; } }
	return 0; }
int main(){ pthread_t a;
	pthread_mutex_lock(&m);
	pthread_create(&a,0,cw,0);
	atomic_store(&stop, 1);
	pthread_join(a,0); pthread_mutex_unlock(&m); return 0; }
