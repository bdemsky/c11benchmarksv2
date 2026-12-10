// EXPECT: -g => Deadlock detected
// A poll that waits forever on an eventfd nobody writes is a deadlock in -g.
#include <pthread.h>
#include <poll.h>
#include <unistd.h>
#include <sys/eventfd.h>
int e;
void *T(void *a){ struct pollfd pf={e,POLLIN,0}; poll(&pf,1,-1); return 0; }
int main(){ pthread_t a; e = eventfd(0,EFD_NONBLOCK); pthread_create(&a,0,T,0);
  pthread_join(a,0); return 0; }
