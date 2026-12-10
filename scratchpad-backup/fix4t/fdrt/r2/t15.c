// a poll whose answer changes under replay: the replayed read is of another location
#include <pthread.h>
#include <stdatomic.h>
#include <poll.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
int p[2]; atomic_int c, d, x, g;
void *T(void *a){ int v = atomic_load(&x); write(p[1],"x",1); atomic_store(&g,1); return 0; }
void *M(void *a){ struct pollfd pf={p[0],POLLIN,0};
  int k = poll(&pf,1,0), v;
  if (k) { v = atomic_load(&c); assert(v==5); } else { v = atomic_load(&d); assert(v==7); }
  atomic_store(&x,1);
  printf("k=%d v=%d\n",k,v); return 0; }
int main(){ pthread_t a,b; pipe(p); atomic_store(&c,5); atomic_store(&d,7);
  pthread_create(&a,0,T,0); pthread_create(&b,0,M,0);
  pthread_join(a,0); pthread_join(b,0); return 0; }
