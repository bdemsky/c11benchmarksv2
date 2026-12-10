#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <limits.h>
#include <unistd.h>
#include <time.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <sys/syscall.h>
#include <linux/futex.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
static long fx(void *a, int op, uint32_t v, void *to, void *a2, uint32_t v3){ return syscall(SYS_futex,a,op,v,to,a2,v3); }
// Drepper mutex 
atomic_int lk; int inside; long shared;
static void lock(void){ int c = 0; if (atomic_compare_exchange_strong(&lk,&c,1)) return;
  if (c != 2) c = atomic_exchange(&lk,2);
  while (c != 0) { fx(&lk,FUTEX_WAIT_PRIVATE,2,0,0,0); c = atomic_exchange(&lk,2); } }
static void unlock(void){ if (atomic_fetch_sub(&lk,1) != 1) { atomic_store(&lk,0); fx(&lk,FUTEX_WAKE_PRIVATE,1,0,0,0); } }
sem_t items, space; int q[4], qh, qt;
atomic_int ev; atomic_int cv_seq, cv_m;
void *prod(void *a){ for (int i=0;i<6;i++){ sem_wait(&space); lock(); if (inside++) BUG("mutex\n"); q[qt++%4]=i; shared++; inside--; unlock(); sem_post(&items);} return 0; }
void *cons(void *a){ struct timespec ts; for (int i=0;i<6;i++){
    if (i&1) { while (sem_trywait(&items)) { if (errno!=EAGAIN) BUG("trywait errno\n"); usleep(10);} }
    else if (i&2) { clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec+=100; if (sem_timedwait(&items,&ts)) BUG("sem_timedwait 100s failed errno=%d\n", errno); }
    else sem_wait(&items);
    lock(); if (inside++) BUG("mutex\n"); (void)q[qh++%4]; inside--; unlock(); sem_post(&space);} return 0; }
// event: waiters wait for ev != 0; waker sets and wakes all with WAKE_OP / REQUEUE / WAKE
void *waiter(void *a){ while (atomic_load(&ev)==0) { long r = fx(&ev,FUTEX_WAIT,0,0,0,0); if (r && errno!=EAGAIN) BUG("futex wait errno %d\n", errno); } return 0; }
int main(){ pthread_t p[2], c[2], w[3]; sem_init(&items,0,0); sem_init(&space,0,4);
  for (int i=0;i<2;i++){ pthread_create(&p[i],0,prod,0); pthread_create(&c[i],0,cons,0); }
  for (int i=0;i<3;i++) pthread_create(&w[i],0,waiter,0);
  for (int i=0;i<2;i++){ pthread_join(p[i],0); pthread_join(c[i],0); }
  if (shared != 12) BUG("shared %ld\n", shared);
  int sv; sem_getvalue(&items,&sv); if (sv) BUG("items %d\n", sv); sem_getvalue(&space,&sv); if (sv!=4) BUG("space %d\n", sv);
  long n;
#if MODE==0
  atomic_store(&ev,1); n = fx(&ev,FUTEX_WAKE,INT_MAX,0,0,0);
#elif MODE==1
  // WAKE_OP: set cv_m = 1 and wake ev waiters; ev set before
  atomic_store(&ev,1); n = fx(&ev,FUTEX_WAKE_OP,INT_MAX,(void*)1L,&cv_m,FUTEX_OP(FUTEX_OP_SET,1,FUTEX_OP_CMP_EQ,0));
  if (atomic_load(&cv_m)!=1) BUG("wake_op did not set\n");
#else
  atomic_store(&ev,1); n = fx(&ev,FUTEX_CMP_REQUEUE,1,(void*)(long)INT_MAX,&cv_m,1);
  if (n < 0) BUG("cmp_requeue failed errno %d\n", errno);
  fx(&cv_m,FUTEX_WAKE,INT_MAX,0,0,0);
#endif
  if (n < 0 || n > 3) BUG("wake count %ld\n", n);
  for (int i=0;i<3;i++) pthread_join(w[i],0);
  if (fx(&ev,FUTEX_WAKE,INT_MAX,0,0,0) != 0) BUG("wake with no waiters returned nonzero\n");
  if (fx(&ev,FUTEX_WAIT,5,0,0,0) != -1 || errno != EAGAIN) BUG("wait value mismatch\n");
  return 0; }
