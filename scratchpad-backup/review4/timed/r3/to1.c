// polling loop with two different timed calls per iteration
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <sched.h>
atomic_int stop;
void *t(void *a){ while (!atomic_load(&stop)) { usleep(100); sched_yield(); } return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0); atomic_store(&stop,1); pthread_join(p,0); return 0; }
