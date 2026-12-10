// poll on socket + eventfd, infinite timeout; worker wakes through the eventfd; data plain
#include <unistd.h>
#include <poll.h>
#include <sys/eventfd.h>
#include <sys/socket.h>
#include <pthread.h>
#include <stdint.h>
#include <assert.h>
int e, s[2]; int data;
void *W(void*a){ data=1; uint64_t one=1; write(e,&one,8); return 0; }
int main(){ pthread_t t; e=eventfd(0,EFD_NONBLOCK); socketpair(AF_UNIX,SOCK_STREAM,0,s); pthread_create(&t,0,W,0);
  struct pollfd pf[2]={{s[0],POLLIN,0},{e,POLLIN,0}};
  int k=poll(pf,2,-1); assert(k==1 && pf[1].revents==POLLIN); uint64_t v; read(e,&v,8); assert(data==1);
  pthread_join(t,0); return 0; }
