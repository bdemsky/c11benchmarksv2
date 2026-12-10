// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x30 => Number of buggy executions: 0
// select() on an EFD_SEMAPHORE eventfd: readiness and eventfd_read/
// eventfd_write (glibc calls read/write internally) are modelled, and the
// write synchronizes with the select that sees it.
#include <pthread.h>
#include <sys/select.h>
#include <unistd.h>
#include <stdatomic.h>
#include <assert.h>
#include <sys/eventfd.h>
int e; atomic_int flag;
void *T(void *a){ atomic_store_explicit(&flag,1,memory_order_relaxed); eventfd_write(e, 1); return 0; }
int main(){ pthread_t a; e = eventfd(0,EFD_NONBLOCK|EFD_SEMAPHORE); pthread_create(&a,0,T,0);
  fd_set r; FD_ZERO(&r); FD_SET(e,&r);
  int k = select(e+1,&r,0,0,0); assert(k==1 && FD_ISSET(e,&r));
  eventfd_t v; assert(eventfd_read(e,&v)==0 && v==1);
  assert(atomic_load_explicit(&flag,memory_order_relaxed)==1);
  assert(eventfd_read(e,&v)!=0);
  pthread_join(a,0); return 0; }
