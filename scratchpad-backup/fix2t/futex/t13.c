// poll result decides which atomic is read next
#include <pthread.h>
#include <stdatomic.h>
#include <poll.h>
#include <unistd.h>
#include <stdio.h>
int p[2]; atomic_int c, d;
void *t(void *a){ write(p[1],"x",1); atomic_store(&d,1); atomic_store(&c,1); return 0; }
int main(){ pthread_t a; pipe(p); struct pollfd pf={p[0],POLLIN,0};
  pthread_create(&a,0,t,0);
  int k = poll(&pf,1,0), v;
  if (k) v = atomic_load(&c); else v = atomic_load(&d);
  printf("k=%d v=%d\n",k,v);
  pthread_join(a,0); return 0; }
