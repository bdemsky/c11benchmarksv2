// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x30 => Number of buggy executions: 0
// A signal is for the threads waiting when it is sent: B, which starts
// waiting after the first signal, must not take it from A (A would then
// miss it and, if the second signal woke B, never wake: a false deadlock).
#include <pthread.h>
#include <assert.h>
#include <stdatomic.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int a, b;
atomic_int awaiting;	/* set under m before A waits: main's lock then follows A's wait */
void *A(void *x){ pthread_mutex_lock(&m); awaiting = 1; while(!a) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
void *B(void *x){ pthread_mutex_lock(&m); while(!b) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t ta, tb;
 pthread_create(&ta,0,A,0);
 while (!awaiting) ;
 pthread_mutex_lock(&m); a=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 pthread_create(&tb,0,B,0);
 pthread_mutex_lock(&m); b=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 pthread_join(ta,0); pthread_join(tb,0); return 0; }
