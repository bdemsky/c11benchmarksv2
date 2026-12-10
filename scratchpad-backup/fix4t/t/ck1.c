// a timestamp taken after a sleep in one thread, checked against the clock in another
#include <pthread.h>
#include <stdatomic.h>
#include <time.h>
#include <unistd.h>
#include <assert.h>
_Atomic long stamp;
static long now(void){ struct timespec ts; clock_gettime(CLOCK_MONOTONIC,&ts); return ts.tv_sec * 1000000000L + ts.tv_nsec; }
void *t(void *a){ usleep(500000); atomic_store(&stamp, now()); return 0; }
int main(){ pthread_t p; pthread_create(&p,0,t,0);
  long s; while ((s = atomic_load(&stamp)) == 0) ;
  assert(now() >= s);      // the message was stamped in the past
  pthread_join(p,0); return 0; }
