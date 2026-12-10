// stop flag + poll timeout loop (worker checks an atomic flag every 10 ms, nothing ever written to the pipe)
#include <unistd.h>
#include <poll.h>
#include <pthread.h>
#include <stdatomic.h>
int p[2]; atomic_int stop;
void *W(void*a){ struct pollfd pf={p[0],POLLIN,0}; while (!atomic_load(&stop)) poll(&pf,1,10); return 0; }
int main(){ pthread_t t; pipe(p); pthread_create(&t,0,W,0);
  atomic_store(&stop,1); pthread_join(t,0); return 0; }
