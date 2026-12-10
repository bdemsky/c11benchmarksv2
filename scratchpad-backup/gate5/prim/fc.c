// first pthread call of the program (V)
#include <pthread.h>
#include <semaphore.h>
#include <time.h>
#include <stdio.h>
#include <sys/prctl.h>
#include <string.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int main() {
	struct timespec ts = {0, 0};
	char nm[32] = "";
#if V == 0
	pthread_mutex_destroy(&m);
#elif V == 1
	pthread_cond_broadcast(&c);
#elif V == 2
	pthread_cond_timedwait(&c, &m, &ts);
#elif V == 3
	pthread_mutex_timedlock(&m, &ts);
#elif V == 4
	pthread_rwlock_unlock(&rw);
#elif V == 5
	pthread_mutexattr_t a; pthread_mutexattr_init(&a); pthread_mutexattr_settype(&a, PTHREAD_MUTEX_RECURSIVE);
	pthread_mutex_init(&m, &a); pthread_mutex_lock(&m); pthread_mutex_lock(&m); pthread_mutex_unlock(&m); pthread_mutex_unlock(&m);
#elif V == 6
	prctl(PR_SET_NAME, "abcdefghijklmnopqrstuvwxyz"); prctl(PR_GET_NAME, nm); 
	pthread_mutex_lock(&m); char n2[32]; prctl(PR_GET_NAME, n2); pthread_getname_np(pthread_self(), nm, 32);
	printf("OUT %s %s\n", nm, n2);
#elif V == 7
	pthread_mutex_unlock(&m);
#elif V == 8
	pthread_cond_destroy(&c); pthread_rwlock_destroy(&rw);
#endif
	printf("OUT done\n");
	return 0;
}
