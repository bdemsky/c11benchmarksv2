// EXPECT: -x5 => Number of complete, bug-free executions: 5
// EXPECT: -g => TruSt: complete executions: 1
// pthread_exit() in a thread other than main returns its value to the joiner.
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
atomic_int x;
void *t(void *a){ atomic_store(&x,1); pthread_exit((void*)7); }
int main(){ pthread_t a; void *r; pthread_create(&a,0,t,0); pthread_join(a,&r);
 assert((long)r == 7 && atomic_load(&x) == 1); return 0; }
