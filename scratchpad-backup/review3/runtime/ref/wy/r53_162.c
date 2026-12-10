// [['semp', 'mtl', 'wr'], ['mtl']] sem0=1
// ref: dl=False outs=['OUT 2 1 0 0 1', 'OUT 2 1 0 1 0', 'OUT 4 1 0 0 0']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
#include <stdatomic.h>
#include <time.h>
#include <unistd.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h, k; atomic_int flag; pthread_barrier_t bar; pthread_once_t once = PTHREAD_ONCE_INIT;
void initf(void){ k += 1; }
#define TS struct timespec ts; clock_gettime(CLOCK_REALTIME,&ts); ts.tv_sec += 1;
void *t0(void *a){ long r = 0;
 sem_post(&s);
 { TS if (pthread_mutex_timedlock(&m,&ts)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1; }
 pthread_rwlock_wrlock(&rw); h += 1; pthread_rwlock_unlock(&rw);
 return (void *)r; }
void *t1(void *a){ long r = 0;
 { TS if (pthread_mutex_timedlock(&m,&ts)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1; }
 return (void *)r; }
int main(){ pthread_t p[2]; void *r[2]; sem_init(&s,0,1); pthread_barrier_init(&bar,0,2);
 pthread_create(&p[1],0,t1,0); r[0] = t0(0); pthread_join(p[1],&r[1]);
 dprintf(2, "OUT %d %d %d %ld %ld\n", g, h, k, (long)r[0], (long)r[1]); return 0; }
