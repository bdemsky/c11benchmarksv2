// event loop wakeup: worker sets plain data, writes eventfd; loop polls, reads, uses data
#include <unistd.h>
#include <sys/eventfd.h>
#include <poll.h>
#include <pthread.h>
#include <stdio.h>
#include <stdint.h>
#include <assert.h>
int efd; int data;
void *W(void*a){ data = 42; uint64_t one=1; write(efd,&one,8); return 0; }
int main(){ pthread_t t; efd = eventfd(0, EFD_NONBLOCK|EFD_CLOEXEC); pthread_create(&t,0,W,0);
  struct pollfd pf={efd,POLLIN,0};
  int k; while ((k=poll(&pf,1,-1))<=0) ;
  uint64_t v; int n=read(efd,&v,8); assert(n==8 && v==1); assert(data==42);
  pthread_join(t,0); return 0; }
