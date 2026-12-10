// pthread_cond_init (or signal/wait/destroy) as the program's first pthread call
#include <pthread.h>
#include <stdio.h>
pthread_cond_t c; pthread_cond_t c2 = PTHREAD_COND_INITIALIZER;
void *thr(void *a){ return 0; }
int main(){
#if MODE==0
  pthread_cond_init(&c, 0);
#elif MODE==1
  pthread_cond_signal(&c2);
#elif MODE==2
  pthread_cond_destroy(&c2);
#elif MODE==3
  pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_mutex_unlock(&m);
#endif
  pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0); fprintf(stderr,"ok\n"); return 0; }
