// lost wakeup: waiter checks flag, announces waiting, polls; waker sets flag and writes only if waiting
#include <unistd.h>
#include <poll.h>
#include <sys/eventfd.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
int e; atomic_int flag, waiting;
void *W(void*a){ atomic_store(&flag,1); if (atomic_load(&waiting)) { uint64_t one=1; write(e,&one,8);} return 0; }
int main(){ pthread_t t; e=eventfd(0,0); pthread_create(&t,0,W,0);
  if (!atomic_load(&flag)) { atomic_store(&waiting,1); struct pollfd pf={e,POLLIN,0}; poll(&pf,1,-1); }
  pthread_join(t,0); return 0; }
