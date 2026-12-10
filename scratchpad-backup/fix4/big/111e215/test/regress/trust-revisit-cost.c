// TruSt (-g): the revisit checks must not be superlinear per event.  Each
// write of wr is a backward-revisit candidate for rd's read; the check
// computed the co-maximal kept write with an O(writes * reads^2) scan,
// and every read rebuilt the whole SC check although the program has no
// SC access.  This took over 2 minutes (the shadPS4 audioout harness never
// finished its first, 100000-event execution in 30 minutes); now a
// fraction of a second.  GenMC explores 301.
// EXPECT: -g => TruSt: complete executions: 301$
#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *rd(void *a){ return (void*)(long)atomic_load_explicit(&x, memory_order_relaxed); }
void *wr(void *a){ for (int i=0;i<300;i++) atomic_store_explicit(&x, atomic_load_explicit(&x, memory_order_relaxed)+1, memory_order_relaxed); return 0;}
int main(){ pthread_t a,b; pthread_create(&a,0,rd,0); pthread_create(&b,0,wr,0); pthread_join(a,0); pthread_join(b,0); return 0;}
