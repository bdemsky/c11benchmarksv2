#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <sched.h>
#include <sys/resource.h>
#include <stdlib.h>
atomic_int x;
void *t(void *a){ atomic_store_explicit(&x,1,memory_order_relaxed); return 0;}
int main(){
 atomic_store_explicit(&x,0,memory_order_relaxed); int leak = 0;
 if (getenv("AFF")) { cpu_set_t cs; sched_getaffinity(0,sizeof cs,&cs); leak = CPU_COUNT(&cs)==1; CPU_ZERO(&cs); CPU_SET(0,&cs); sched_setaffinity(0,sizeof cs,&cs); }
 else { int n0 = getpriority(PRIO_PROCESS,0); leak = n0 >= 5; setpriority(PRIO_PROCESS,0,n0+5); }
 pthread_t th; pthread_create(&th,0,t,0); int v=atomic_load_explicit(&x,memory_order_relaxed); pthread_join(th,0);
 assert(!leak);
 return 0; }
