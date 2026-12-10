#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <unistd.h>
#include <poll.h>
#include <time.h>
#include <semaphore.h>
#include <stdatomic.h>
#include <sys/select.h>
atomic_int flag; pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int pfd[2];
static struct timespec in_ms(clockid_t clk, long ms) { struct timespec t; clock_gettime(clk, &t);
	t.tv_nsec += ms * 1000000; while (t.tv_nsec >= 1000000000) { t.tv_sec++; t.tv_nsec -= 1000000000; } return t; }
void *b(void *a){ struct timespec ts; 
#if MODE==0
  poll(0,0,100);
#elif MODE==1
  ts = in_ms(CLOCK_REALTIME,100); pthread_mutex_timedlock(&m,&ts);   // main holds m: times out
#elif MODE==2
  ts = in_ms(CLOCK_REALTIME,100); sem_timedwait(&s,&ts);
#elif MODE==3
  ts = in_ms(CLOCK_REALTIME,100); pthread_rwlock_timedrdlock(&rw,&ts);
#elif MODE==4
  struct timeval tv = {0,100000}; select(0,0,0,0,&tv);
#elif MODE==5
  struct pollfd p = { pfd[0], POLLIN, 0 }; poll(&p,1,100);     // nobody writes: times out
#elif MODE==6
  ts = in_ms(CLOCK_REALTIME,100); pthread_mutex_lock(&m); while (pthread_cond_timedwait(&c,&m,&ts)==0); pthread_mutex_unlock(&m);
#elif MODE==7
  pthread_t self = pthread_self(); ts = in_ms(CLOCK_REALTIME,100); pthread_timedjoin_np(*(pthread_t*)a,0,&ts);
#endif
  atomic_store(&flag,1); return 0; }
int main(){ pthread_t t, mainid = pthread_self(); sem_init(&s,0,0); pipe(pfd);
#if MODE==1
  pthread_mutex_lock(&m);
#elif MODE==3
  pthread_rwlock_wrlock(&rw);
#endif
  pthread_create(&t,0,b,&mainid);
#ifdef YIELD
  while (!atomic_load(&flag)) sched_yield();
#else
  while (!atomic_load(&flag)) ;
#endif
#if MODE==1
  pthread_mutex_unlock(&m);
#elif MODE==3
  pthread_rwlock_unlock(&rw);
#endif
  pthread_join(t,0); return 0; }
