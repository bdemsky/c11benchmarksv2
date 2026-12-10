// condvar: bounded buffer with timed and untimed waits, signal (not broadcast)
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
#include <errno.h>
#include <time.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t ne = PTHREAD_COND_INITIALIZER, nf = PTHREAD_COND_INITIALIZER;
int cnt, produced, consumed;
#define CAP 2
#define ITEMS 6
void *prod(void *a){
  for(int i=0;i<ITEMS;i++){
    pthread_mutex_lock(&m);
    while(cnt==CAP) pthread_cond_wait(&nf,&m);
    cnt++; produced++;
    pthread_cond_signal(&ne);
    pthread_mutex_unlock(&m);
  } return 0; }
void *cons(void *a){
  long timed=(long)a;
  for(int i=0;i<ITEMS;i++){
    pthread_mutex_lock(&m);
    while(cnt==0){
      if (timed){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=1000;
        int r = pthread_cond_timedwait(&ne,&m,&ts);
        assert(r==0 || r==ETIMEDOUT);
      } else pthread_cond_wait(&ne,&m);
    }
    cnt--; consumed++;
    pthread_cond_signal(&nf);
    pthread_mutex_unlock(&m);
  } return 0; }
int main(){ pthread_t p1,p2,c1,c2;
  pthread_create(&p1,0,prod,0); pthread_create(&p2,0,prod,0);
  pthread_create(&c1,0,cons,(void*)0); pthread_create(&c2,0,cons,(void*)1);
  pthread_join(p1,0); pthread_join(p2,0); pthread_join(c1,0); pthread_join(c2,0);
  assert(produced==2*ITEMS && consumed==2*ITEMS && cnt==0);
  return 0; }
