// a poll whose answer changes under replay
#include <pthread.h>
#include <stdatomic.h>
#include <poll.h>
#include <unistd.h>
#include <stdio.h>
int p[2]; atomic_int c, d, x, g;
void *T(void *a){ int v = atomic_load(&x); write(p[1],"x",1); atomic_store(&g,1); return 0; }
void *M(void *a){ struct pollfd pf={p[0],POLLIN,0};
  int k = poll(&pf,1,0), v;
  if (k) v = atomic_load(&c); else v = atomic_load(&d);
  atomic_store(&x,1);
  printf("k=%d\n",k); return 0; }
int main(){ pthread_t a,b; pipe(p);
  pthread_create(&a,0,T,0); pthread_create(&b,0,M,0);
  pthread_join(a,0); pthread_join(b,0); return 0; }
