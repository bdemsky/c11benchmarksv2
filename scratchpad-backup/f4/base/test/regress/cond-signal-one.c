// EXPECT: -g => Deadlock detected
// A signal wakes at most one waiter.  In -g, signal used to increment a
// counter that every waiter compared with the value it read before
// waiting, so one signal woke both waiters here and -g missed the deadlock
// (one waiter never wakes) that fuzzing finds.
#include <pthread.h>
#include <assert.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int ready;
void *w(void *a){ pthread_mutex_lock(&m); while(!ready) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a,b;
 pthread_create(&a,0,w,0); pthread_create(&b,0,w,0);
 pthread_mutex_lock(&m); ready=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 pthread_join(a,0); pthread_join(b,0); return 0; }
