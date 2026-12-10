// self-pipe trick: signal handler writes the pipe, main polls
#include <unistd.h>
#include <poll.h>
#include <signal.h>
#include <pthread.h>
#include <assert.h>
int p[2];
void h(int s){ write(p[1],"s",1); }
void *W(void*a){ kill(getpid(),SIGUSR1); return 0; }
int main(){ pthread_t t; pipe(p); signal(SIGUSR1,h); pthread_create(&t,0,W,0);
  struct pollfd pf={p[0],POLLIN,0}; int k=poll(&pf,1,-1); assert(k==1); char c; read(p[0],&c,1);
  pthread_join(t,0); return 0; }
