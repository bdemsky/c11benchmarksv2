// EXPECT: -x2 => Total executions: 2
// EXPECT: -g => TruSt: complete executions: 1
// pthread_cond_signal, _broadcast, _wait, _destroy and the timed waits,
// and pthread_mutex_unlock, as the program's first pthread call crashed:
// they used the model before creating it (review round 3, finding 17).
#include <pthread.h>
#include <time.h>
pthread_cond_t c = PTHREAD_COND_INITIALIZER, c2 = PTHREAD_COND_INITIALIZER;
pthread_cond_t c3 = PTHREAD_COND_INITIALIZER;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *thr(void *a){ return 0; }
int main(){
  pthread_cond_signal(&c);
  pthread_cond_broadcast(&c2);
  pthread_cond_destroy(&c3);
  struct timespec ts; clock_gettime(CLOCK_REALTIME, &ts);
  pthread_mutex_lock(&m);
  pthread_cond_timedwait(&c, &m, &ts);
  pthread_mutex_unlock(&m);
  pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0); return 0; }
