// worker loop: sleep 1ms, then check a mutex-protected flag
#include <unistd.h>
#include <pthread.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int flag;
void *W(void*a){ pthread_mutex_lock(&m); flag=1; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pthread_create(&t,0,W,0);
  for(;;){ usleep(1000); pthread_mutex_lock(&m); int f=flag; pthread_mutex_unlock(&m); if (f) break; }
  pthread_join(t,0); return 0; }
