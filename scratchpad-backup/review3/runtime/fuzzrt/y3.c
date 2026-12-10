// yield loop making non-atomic progress under a mutex, other thread blocked in cond wait until signalled at the end
#include <pthread.h>
#include <stdio.h>
#include <sched.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int count, done;
void *thr(void *a){ pthread_mutex_lock(&m); while(!done) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0);
  for (int i=0;i<30000;i++){ pthread_mutex_lock(&m); count++; pthread_mutex_unlock(&m); sched_yield(); }
  pthread_mutex_lock(&m); done=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  pthread_join(t,0); printf("done %d\n",count); return 0; }
