// correct: retry the wake until it wakes the (announced) waiter
#include <pthread.h>
#include <stdatomic.h>
#include <sched.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_uint w; atomic_int waiting;
void *t(void *a){ atomic_store(&waiting,1); syscall(SYS_futex,&w,FUTEX_WAIT_PRIVATE,0,0,0,0); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0);
  while(!atomic_load(&waiting)) ;
  while (syscall(SYS_futex,&w,FUTEX_WAKE_PRIVATE,1,0,0,0)==0) sched_yield();
  pthread_join(a,0); return 0; }
