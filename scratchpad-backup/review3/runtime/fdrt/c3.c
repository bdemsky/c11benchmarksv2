// two workers post one eventfd, loop thread drains (GLib-like), nonblocking
#include <unistd.h>
#include <sys/eventfd.h>
#include <poll.h>
#include <pthread.h>
#include <stdint.h>
#include <stdatomic.h>
#include <assert.h>
int e; atomic_int jobs; int done;
void *W(void*a){ atomic_fetch_add(&jobs,1); uint64_t one=1; write(e,&one,8); return 0; }
int main(){ pthread_t r1,r2; e=eventfd(0,EFD_NONBLOCK);
  pthread_create(&r1,0,W,0); pthread_create(&r2,0,W,0);
  while (done<2){ struct pollfd pf={e,POLLIN,0}; poll(&pf,1,-1); uint64_t v; if (read(e,&v,8)==8) { done += atomic_exchange(&jobs,0); } }
  pthread_join(r1,0); pthread_join(r2,0); return 0; }
