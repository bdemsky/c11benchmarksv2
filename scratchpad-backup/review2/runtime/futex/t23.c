// futex wake counts with 3 waiters, one timed
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <sched.h>
#include <errno.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_uint w; atomic_int woken, timedout;
void *t(void *a){ long r = syscall(SYS_futex,&w,FUTEX_WAIT_PRIVATE,0,0,0,0); if (r==0) atomic_fetch_add(&woken,1); return 0; }
void *tt(void *a){ struct timespec ts={0,300000}; long r = syscall(SYS_futex,&w,FUTEX_WAIT_PRIVATE,0,&ts,0,0);
  if (r==0) atomic_fetch_add(&woken,1); else if (errno==ETIMEDOUT) atomic_fetch_add(&timedout,1); return 0; }
int main(){ pthread_t x[3]; pthread_create(&x[0],0,t,0); pthread_create(&x[1],0,t,0); pthread_create(&x[2],0,tt,0);
  for (int i=0;i<4;i++) sched_yield();
  long r = 0;
  r += syscall(SYS_futex,&w,FUTEX_WAKE_PRIVATE,2,0,0,0);
  r += syscall(SYS_futex,&w,FUTEX_WAKE_PRIVATE,1,0,0,0);
  atomic_store(&w,1);
  r += syscall(SYS_futex,&w,FUTEX_WAKE_PRIVATE,100,0,0,0);
  for(int i=0;i<3;i++) pthread_join(x[i],0);
  /* every wake counted corresponds to a waiter that returned 0 */
  assert(r <= 3 && atomic_load(&woken) >= r);
  return 0; }
