// TruSt (-g): a forward read alternative that cuts a pthread_create
// re-creates the thread; its canonical thread id must be recycled, or
// after 62 such cuts the run aborts with "too many threads (max 64)".
// GenMC explores 462 executions.
// EXPECT: -g => TruSt: complete executions: 462$
// EXPECT: -g => TruSt: pruned \(inconsistent\) executions: 0
#include <pthread.h>
#include <stdatomic.h>
atomic_int x, y;
void *w(void *a){ for(int i=1;i<=6;i++) atomic_store(&x,i); return 0;}
void *c(void *a){ atomic_store(&y,1); return 0;}
void *r(void *a){ pthread_t u; int s=0; for(int i=0;i<5;i++) s+=atomic_load(&x);
 pthread_create(&u,0,c,0); pthread_join(u,0); return 0;}
int main(){ pthread_t t,u; pthread_create(&t,0,w,0); pthread_create(&u,0,r,0);
  pthread_join(t,0); pthread_join(u,0); return 0;}
