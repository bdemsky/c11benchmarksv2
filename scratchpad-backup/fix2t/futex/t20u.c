// worker polls a mutex-protected flag, sleeping in sem_timedwait
#include <pthread.h>
#include <semaphore.h>
#include <time.h>
#include <unistd.h>
sem_t s; pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int done;
void *w(void *a){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts);
  for(;;){ pthread_mutex_lock(&m); int d=done; pthread_mutex_unlock(&m); if(d)break; usleep(1000);} return 0; }
int main(){ pthread_t a; sem_init(&s,0,0); pthread_create(&a,0,w,0);
  pthread_mutex_lock(&m); done=1; pthread_mutex_unlock(&m); pthread_join(a,0); return 0; }
