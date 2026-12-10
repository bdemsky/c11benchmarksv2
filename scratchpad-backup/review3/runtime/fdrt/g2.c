// reader blocked in read()/poll(-1) while the writer sleeps a long time first (fuzzing)
#include <unistd.h>
#include <poll.h>
#include <pthread.h>
#include <assert.h>
int p[2];
void *W(void*a){ sleep(SECS); write(p[1],"x",1); return 0; }
int main(){ pthread_t t; pipe(p); pthread_create(&t,0,W,0);
#ifdef POLL
  struct pollfd pf={p[0],POLLIN,0}; poll(&pf,1,-1);
#endif
  char c; int n=read(p[0],&c,1); assert(n==1);
  pthread_join(t,0); return 0; }
