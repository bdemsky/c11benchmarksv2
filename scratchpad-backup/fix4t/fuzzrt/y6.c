// a thread that works (atomic writes each iteration) and yields after each item, once the other threads are blocked or done
#include <pthread.h>
#include <stdio.h>
#include <sched.h>
#include <stdatomic.h>
atomic_int items; pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; int done;
void *waiter(void *a){ pthread_mutex_lock(&m); while(!done) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_create(&t,0,waiter,0);
  for (int i=0;i<30000;i++){ atomic_fetch_add(&items,1); sched_yield(); }
  pthread_mutex_lock(&m); done=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  pthread_join(t,0); return 0; }
