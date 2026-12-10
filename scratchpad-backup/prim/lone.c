#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
atomic_int f;
int main(){
#ifdef YIELD
 while(!atomic_load(&f)) sched_yield();
#else
 while(!atomic_load(&f)) ;
#endif
 return 0; }
