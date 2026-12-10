// polling loop that signals a condvar each round
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
atomic_int stop; pthread_cond_t c = PTHREAD_COND_INITIALIZER;
void *t(void *a){ while (!atomic_load(&stop)) { pthread_cond_signal(&c); usleep(100); } return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0); atomic_store(&stop,1); pthread_join(p,0); return 0; }
