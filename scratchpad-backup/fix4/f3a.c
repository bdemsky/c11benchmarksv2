// epoll loop woken by an eventfd; then a racy atomic read whose stale value is a bug
#include <unistd.h>
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <poll.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <assert.h>
#include <stdlib.h>
int e; atomic_int b;
void *W(void*a){ uint64_t one=1; write(e,&one,8); return 0; }
void *X(void*a){ atomic_store_explicit(&b,1,memory_order_relaxed); return 0; }
int main(){ pthread_t t,u; e=eventfd(0,0);
#ifdef POLL
  struct pollfd pf={e,POLLIN,0};
#else
  int ep=epoll_create1(0); struct epoll_event ee={EPOLLIN,{.fd=e}},eo[2]; epoll_ctl(ep,EPOLL_CTL_ADD,e,&ee);
#endif
  pthread_create(&t,0,W,0); pthread_create(&u,0,X,0);
#ifdef POLL
  int k=poll(&pf,1,-1);
#else
  int k=epoll_wait(ep,eo,2,-1);
#endif
  assert(k==1); uint64_t v; int n=read(e,&v,8); assert(n==8);
  if (atomic_load_explicit(&b,memory_order_relaxed)!=1) abort();   // BUG: X may not have run yet
  pthread_join(t,0); pthread_join(u,0); return 0; }
