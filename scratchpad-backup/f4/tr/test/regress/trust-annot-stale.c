// TruSt (-g): the load annotation of T's spin loop (exit iff flag == 1)
// must apply to that load only.  It was cleared only when a new read
// consumed it, so after a replayed spin load it stayed pending and was
// applied to the unrelated load of y, which then skipped y == 2.
// GenMC explores 6.
// EXPECT: -g => TruSt: complete executions: 6$
#include <pthread.h>
#include <stdatomic.h>
atomic_int flag, x, y;
void *V(void *a){ atomic_store(&y,2); atomic_store(&y,3); return 0;}
void *U(void *a){ return (void*)(long)atomic_load(&x);}
void *T(void *a){ while (atomic_load(&flag) != 1) ; atomic_store(&x,1); int r=atomic_load(&y); return (void*)(long)r;}
int main(){ pthread_t tv, tt, tu;
  atomic_store(&flag,1);
  pthread_create(&tv,0,V,0); pthread_create(&tu,0,U,0); pthread_create(&tt,0,T,0);
  pthread_join(tv,0); pthread_join(tt,0); pthread_join(tu,0); return 0;}
