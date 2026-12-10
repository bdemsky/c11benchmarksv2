// fuzz: poll with 30s timeout must not time out while writer writes after 50ms sleep
#include <unistd.h>
#include <poll.h>
#include <pthread.h>
#include <assert.h>
#include <stdio.h>
int p[2];
void *W(void*a){ usleep(50000); write(p[1],"x",1); return 0; }
int main(){ pthread_t t; pipe(p); pthread_create(&t,0,W,0);
  struct pollfd pf={p[0],POLLIN,0}; int k=poll(&pf,1,30000);
#ifndef GMODE
  assert(k==1);
#endif
  if(k){char c; read(p[0],&c,1);}
  pthread_join(t,0); return 0; }
