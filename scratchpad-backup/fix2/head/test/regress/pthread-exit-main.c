// EXPECT: -x10 => Total executions: 10
// EXPECT: -g => TruSt: complete executions: [1-9]
// main calls pthread_exit(): the other threads must run on.  Since main's
// pthread_exit exited the program's initial thread, which the model runs
// on, the run hung as soon as main exited before the others.
#include <pthread.h>
#include <stdatomic.h>
atomic_int x;
void *t(void *a){ atomic_store(&x,1); return 0; }
void *t2(void *a){ atomic_load(&x); return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t2,0); pthread_exit(0); }
