#include <pthread.h>
#include <sched.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *p(void *a){ pthread_mutex_lock(&m); pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,p,0);
  while (pthread_mutex_trylock(&m) != 0) ;
  pthread_mutex_unlock(&m);
  pthread_join(a,0); return 0; }
