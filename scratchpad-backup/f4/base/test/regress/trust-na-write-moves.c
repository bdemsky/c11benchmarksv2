// TruSt (-g): a backward revisit changes the real creation order of the
// nested threads a2 and b2, so b2's malloc arena (and stack) move.  The
// plain stores (atomic_init) b2 makes, read by its later atomic loads, must
// be matched to the recorded ones by structure, not by address; otherwise
// the replay is pruned and an execution is lost.  GenMC explores 2.
// EXPECT: -g => TruSt: complete executions: 2$
// EXPECT: -g => TruSt: pruned \(inconsistent\) executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
atomic_int x;
void *a2(void *a){ atomic_int *p=malloc(2*sizeof(*p)); atomic_init(p,7); atomic_init(p+1,8); return (void*)(long)(atomic_load(p+1)+atomic_load(p));}
void *b2(void *a){ atomic_int q[2]; atomic_int *p=malloc(2*sizeof(*p)); atomic_init(p,5); atomic_init(p+1,6); atomic_init(q,1); atomic_init(q+1,2);
  int v=atomic_load(p+1)+atomic_load(q+1)+atomic_load(p)+atomic_load(q); atomic_store(&x,v); return 0;}
void *ta(void *a){ pthread_t t; int r=atomic_load(&x); pthread_create(&t,0,a2,0); pthread_join(t,0); return 0;}
void *tb(void *a){ pthread_t t; pthread_create(&t,0,b2,0); pthread_join(t,0); return 0;}
int main(){ pthread_t t,u; pthread_create(&t,0,ta,0); pthread_create(&u,0,tb,0); pthread_join(t,0); pthread_join(u,0); return 0;}
