// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x20 => Number of buggy executions: 0
// Retry loops around timed waits (condition variable, semaphore, futex).
// In -g a timed wait can always time out, and each iteration of the
// condition variable loop writes the mutex word, so the loops ran to the
// event bound.  A timeout that repeats the previous one with no write in
// between now blocks, as GenMC does for spin loops.
#include <pthread.h>
#include <semaphore.h>
#include <errno.h>
#include <time.h>
#include <stdatomic.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
sem_t s;
atomic_uint fw;
int ready;
void *cw(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=1;
	pthread_mutex_lock(&m); while(!ready) pthread_cond_timedwait(&c,&m,&ts);
	pthread_mutex_unlock(&m); return 0; }
void *sw(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=1;
	while (sem_timedwait(&s, &ts) != 0) ; return 0; }
void *fwt(void *a){ struct timespec ts = { 0, 1000000 };
	while (atomic_load(&fw) == 0)
		syscall(SYS_futex, &fw, FUTEX_WAIT_PRIVATE, 0, &ts, 0, 0);
	return 0; }
int main(){ pthread_t a,b,d; sem_init(&s,0,0);
	pthread_create(&a,0,cw,0); pthread_create(&b,0,sw,0); pthread_create(&d,0,fwt,0);
	pthread_mutex_lock(&m); ready=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
	sem_post(&s);
	atomic_store(&fw, 1); syscall(SYS_futex, &fw, FUTEX_WAKE_PRIVATE, 1, 0, 0, 0);
	pthread_join(a,0); pthread_join(b,0); pthread_join(d,0); return 0; }
