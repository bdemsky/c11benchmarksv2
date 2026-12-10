// spin until a deadline (no yield), other thread blocked in an untimed cond wait
#include <pthread.h>
#include <stdio.h>
#include <time.h>
#include <stdatomic.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER;
int done; atomic_int flag;
static long long now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec*1000000000LL+t.tv_nsec; }
void *thr(void *a){ pthread_mutex_lock(&m); while(!done) pthread_cond_wait(&c,&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0);
  long long d = now() + 200000000LL;
  while (!atomic_load(&flag) && now() < d) ;
  pthread_mutex_lock(&m); done=1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  pthread_join(t,0); printf("done\n"); return 0; }
