// EXPECT: -x100 => Number of buggy executions: 0
// A timed wait woken by a signal must return 0.  In fuzzing mode a notify
// set no return value, so the wait returned that of the thread's previous
// action: here the ETIMEDOUT of the first wait (about half the runs failed).
#include <pthread.h>
#include <assert.h>
#include <errno.h>
#include <time.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int sig;
void *w(void *a){
 struct timespec past, far; clock_gettime(CLOCK_REALTIME,&past); far=past; past.tv_sec-=10; far.tv_sec+=100000;
 pthread_mutex_lock(&m);
 int r1 = pthread_cond_timedwait(&c,&m,&past);
 if (!sig) { int r2 = pthread_cond_timedwait(&c,&m,&far);
   if (sig && r2==ETIMEDOUT) { printf("r1=%d r2=%d\n", r1, r2); assert(0); } }
 pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a;
 pthread_create(&a,0,w,0);
 pthread_mutex_lock(&m); sig=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 pthread_join(a,0); return 0; }
