// TruSt (-g): the SC consistency search has a step limit (-S).  It used to
// answer "consistent" silently when it gave up (and left no coherence
// order, so backward revisits were silently rejected).  A search that
// gives up must be reported and counted, and the exploration flagged
// incomplete.  With the default limit it explores GenMC's NN.
// EXPECT: -g => TruSt: complete executions: NN$
// EXPECT: -g -S1 => SC consistency searches that gave up: [1-9].*INCOMPLETE
#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
void *t1(void *a){ atomic_store(&x,1); atomic_store(&y,2); return (void*)(long)atomic_load(&y);}
void *t2(void *a){ atomic_store(&y,1); atomic_store(&x,2); return (void*)(long)atomic_load(&x);}
int main(){ pthread_t a,b; pthread_create(&a,0,t1,0); pthread_create(&b,0,t2,0);
  pthread_join(a,0); pthread_join(b,0); return 0;}
