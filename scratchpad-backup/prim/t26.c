// timed futex wait: 'woken' (0) vs timeout is observable
#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_uint w;
void *t(void *a){ syscall(SYS_futex,&w,FUTEX_WAKE_PRIVATE,1,0,0,0); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0);
  struct timespec ts={100,0};
  long r = syscall(SYS_futex,&w,FUTEX_WAIT_PRIVATE,0,&ts,0,0);
  printf("r=%ld errno=%d\n", r, r?errno:0);
  pthread_join(a,0); return 0; }
