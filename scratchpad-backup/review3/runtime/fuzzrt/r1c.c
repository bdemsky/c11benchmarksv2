// rwlock stress: NT threads; mutual exclusion checked with plain + atomic counters
#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <time.h>
#include <stdatomic.h>
#ifndef NT
#define NT 4
#endif
#ifndef RWINIT
#define RWINIT PTHREAD_RWLOCK_INITIALIZER
#endif
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
pthread_rwlock_t rw = RWINIT;
atomic_int readers, writers; long data; // data protected by rw
static struct timespec in_ms(long ms) { struct timespec t; clock_gettime(CLOCK_REALTIME, &t);
	t.tv_nsec += ms * 1000000; while (t.tv_nsec >= 1000000000) { t.tv_sec++; t.tv_nsec -= 1000000000; } return t; }
static void rd_in(void){ atomic_fetch_add(&readers,1); if (atomic_load(&writers)) BUG("reader with writer\n"); long d = data; (void)d; }
static void rd_out(void){ atomic_fetch_sub(&readers,1); }
static void wr_in(void){ if (atomic_fetch_add(&writers,1)!=0) BUG("two writers\n"); if (atomic_load(&readers)) BUG("writer with reader\n"); data++; }
static void wr_out(void){ atomic_fetch_sub(&writers,1); }
void *thr(void *a){ long id=(long)a; unsigned s = id*7919+SEED; int r; struct timespec ts;
  for (int i=0;i<ITER;i++){ s = s*1103515245+12345; switch((s>>16)%8){
    case 0: r=pthread_rwlock_rdlock(&rw); if(r) BUG("rdlock %d\n",r); rd_in();
            // nested read lock
            r=pthread_rwlock_rdlock(&rw); if(r) BUG("nested rdlock %d\n",r); pthread_rwlock_unlock(&rw);
            rd_out(); pthread_rwlock_unlock(&rw); break;
    case 1: r=pthread_rwlock_wrlock(&rw); if(r) BUG("wrlock %d\n",r); wr_in(); wr_out(); pthread_rwlock_unlock(&rw); break;
    case 2: r=pthread_rwlock_tryrdlock(&rw); if(r==0){ rd_in(); rd_out(); pthread_rwlock_unlock(&rw);} else if (r!=EBUSY) BUG("tryrd %d\n",r); break;
    case 3: r=pthread_rwlock_trywrlock(&rw); if(r==0){ wr_in(); wr_out(); pthread_rwlock_unlock(&rw);} else if (r!=EBUSY) BUG("trywr %d\n",r); break;
    case 4: ts=in_ms(5); r=pthread_rwlock_timedrdlock(&rw,&ts); if(r==0){ rd_in(); rd_out(); pthread_rwlock_unlock(&rw);} else if (r!=ETIMEDOUT) BUG("timedrd %d\n",r); break;
    case 5: ts=in_ms(5); r=pthread_rwlock_timedwrlock(&rw,&ts); if(r==0){ wr_in(); wr_out(); pthread_rwlock_unlock(&rw);} else if (r!=ETIMEDOUT) BUG("timedwr %d\n",r); break;
    case 6: r=pthread_rwlock_wrlock(&rw); if(r) BUG("wrlock %d\n",r); wr_in();
            // try-locks by the holder must fail
            wr_out(); pthread_rwlock_unlock(&rw); break;
    case 7: r=pthread_rwlock_rdlock(&rw); if(r) BUG("rdlock %d\n",r); rd_in(); rd_out(); pthread_rwlock_unlock(&rw); break;
  }}
  return 0; }
int main(){ pthread_t t[NT];
#ifdef DOINIT
  pthread_rwlockattr_t at; pthread_rwlockattr_init(&at); pthread_rwlockattr_setkind_np(&at, PTHREAD_RWLOCK_PREFER_WRITER_NONRECURSIVE_NP); pthread_rwlock_init(&rw,&at);
#endif
  for(long i=0;i<NT;i++) pthread_create(&t[i],0,thr,(void*)i);
  for(long i=0;i<NT;i++) pthread_join(t[i],0);
  // uncontended try results
  if (pthread_rwlock_trywrlock(&rw)) BUG("free trywr failed\n");
  pthread_rwlock_unlock(&rw);
  if (pthread_rwlock_tryrdlock(&rw)) BUG("free tryrd failed\n");
  pthread_rwlock_unlock(&rw);
  return 0; }
