// TruSt (-g) keeps pointers to every action of the execution until it
// ends; -m makes collectActions() delete old actions in the middle of an
// execution, leaving those pointers dangling.  The combination is refused.
// EXPECT: -g -m1 -f20 => cannot be combined with -m
// EXPECT: -g => TruSt: complete executions: 3$
// EXPECT: -m1 -f20 -x10 => Total executions: 10
#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *t(void *a){ atomic_store(&x,1); atomic_store(&x,2); return 0;}
int main(){ pthread_t a; pthread_create(&a,0,t,0); int r=atomic_load(&x); pthread_join(a,0); return r;}
