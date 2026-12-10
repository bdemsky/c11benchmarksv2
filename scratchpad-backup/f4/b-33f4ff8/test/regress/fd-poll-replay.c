// EXPECT: -g => TruSt: complete executions: 3
// EXPECT: -g => TruSt: pruned \(inconsistent\) executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x30 => Number of buggy executions: 0
// poll()'s answer came from the kernel, so a -g replay could get another
// answer than the recorded execution and then read another location: the
// execution was silently dropped as pruned (1 complete, 1 pruned).  Pipe
// readability is now a load of the pipe's model word.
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
 return 0; }
int main(){ pthread_t a,b; pipe(p); atomic_store(&c,5); atomic_store(&d,7);
  pthread_create(&a,0,T,0); pthread_create(&b,0,M,0);
  pthread_join(a,0); pthread_join(b,0); return 0; }
