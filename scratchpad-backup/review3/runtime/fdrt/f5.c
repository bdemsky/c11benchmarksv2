// polling loops with finite timeouts
#include <unistd.h>
#include <poll.h>
#include <pthread.h>
#include <assert.h>
int p[2]; int data;
void *W(void*a){ data=7; write(p[1],"x",1); return 0; }
int main(){ pthread_t t; pipe(p); pthread_create(&t,0,W,0);
  struct pollfd pf={p[0],POLLIN,0};
  while (poll(&pf,1,10)==0) {}
  char c; read(p[0],&c,1); assert(data==7);
  pthread_join(t,0); return 0; }
