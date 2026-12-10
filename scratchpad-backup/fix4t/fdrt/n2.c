// same loop, waiting with poll(pipe, 1ms) instead of usleep
#include <unistd.h>
#include <poll.h>
#include <pthread.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; int flag; int p[2];
void *W(void*a){ pthread_mutex_lock(&m); flag=1; pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t; pipe(p); pthread_create(&t,0,W,0);
  for(;;){ struct pollfd pf={p[0],POLLIN,0}; poll(&pf,1,1); pthread_mutex_lock(&m); int f=flag; pthread_mutex_unlock(&m); if (f) break; }
  pthread_join(t,0); return 0; }
