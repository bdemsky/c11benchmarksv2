// test-and-set spinlock that is never released: the classic lone spin
#include <pthread.h>
#include <stdio.h>
#include <sched.h>
#include <stdatomic.h>
atomic_int lk;
void *thr(void *a){ return 0; }
int main(){ pthread_t t; pthread_create(&t,0,thr,0); pthread_join(t,0);
  atomic_exchange(&lk,1);
#ifdef YIELD
  while (atomic_exchange(&lk,1)) sched_yield();
#else
  while (atomic_exchange(&lk,1)) ;
#endif
  return 0; }
