// worker waits for a pthread condition with a timeout in a loop; exits on a stop flag guarded by the mutex; signaller signals. Correct program.
#include <pthread.h>
#include <time.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; int stop, work, done;
void *w(void *a){ pthread_mutex_lock(&m);
  while (!stop) { if (work) { work--; done++; continue; }
    struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec += 1; pthread_cond_timedwait(&c,&m,&ts); }
  pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t p; pthread_create(&p,0,w,0);
  pthread_mutex_lock(&m); work++; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  pthread_mutex_lock(&m); stop = 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  pthread_join(p,0); dprintf(2,"OUT done=%d\n",done); return 0; }
