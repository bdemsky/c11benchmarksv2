#include <pthread.h>
#include <sched.h>
#include <stdatomic.h>
atomic_int go;
void *t(void *a){ while(!atomic_load(&go)) sched_yield(); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0); atomic_store(&go,1); pthread_join(a,0); return 0; }
