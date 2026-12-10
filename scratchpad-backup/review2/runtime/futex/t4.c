// bounded retry: give up after 2 timeouts. Terminates always; gave_up path must be explored.
#include <pthread.h>
#include <semaphore.h>
#include <time.h>
#include <assert.h>
sem_t s;
int main(){ struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts);
  sem_init(&s,0,0); int tries=0, gave_up=0;
  while (sem_timedwait(&s,&ts)!=0) { if (++tries==2) { gave_up=1; break; } }
  assert(!gave_up);   /* must fail: nobody posts */
  return 0; }
