// long sleeps via poll/select and a long poll timeout on a pipe; virtual clock must advance by the timeout
#include <unistd.h>
#include <poll.h>
#include <sys/select.h>
#include <time.h>
#include <stdio.h>
#include <assert.h>
static long long now(){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return t.tv_sec*1000LL+t.tv_nsec/1000000; }
int main(){ int p[2]; pipe(p); long long t0=now();
  poll(0,0,SECS*1000); long long t1=now(); assert(t1-t0>=SECS*1000);
  struct timeval tv={SECS,0}; select(0,0,0,0,&tv); long long t2=now(); assert(t2-t1>=SECS*1000);
  struct pollfd pf={p[0],POLLIN,0}; int k=poll(&pf,1,SECS*1000); long long t3=now(); assert(k==0 && t3-t2>=SECS*1000);
  fd_set r; FD_ZERO(&r); FD_SET(p[0],&r); tv.tv_sec=SECS; k=select(p[0]+1,&r,0,0,&tv); long long t4=now(); assert(k==0 && t4-t3>=SECS*1000 && !FD_ISSET(p[0],&r));
  printf("rc=%lld %lld %lld %lld\n",t1-t0,t2-t1,t3-t2,t4-t3); return 0; }
