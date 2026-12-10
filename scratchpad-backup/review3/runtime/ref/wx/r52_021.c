// [['inc', 'mtl'], ['tryl'], ['rdg', 'twaitp']] sem0=0
// ref: dl=False outs=['OUT 0 0 0 1 1 0', 'OUT 0 0 0 1 1 1', 'OUT 2 0 0 0 1 0', 'OUT 2 0 0 0 1 1', 'OUT 2 0 0 0 1 3', 'OUT 2 0 0 1 0 0', 'OUT 2 0 0 1 0 1', 'OUT 2 0 0 1 0 2', 'OUT 2 0 0 1 0 3', 'OUT 3 0 0 0 1 1', 'OUT 3 0 0 1 0 1', 'OUT 4 0 0 0 0 0', 'OUT 4 0 0 0 0 1', 'OUT 4 0 0 0 0 2', 'OUT 4 0 0 0 0 3', 'OUT 4 0 0 0 0 5', 'OUT 5 0 0 0 0 1']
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
 pthread_mutex_lock(&m); g += 1; pthread_mutex_unlock(&m);
 { TS if (pthread_mutex_timedlock(&m,&ts)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1; }
 return (void *)r; }
void *t1(void *a){ long r = 0;
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 return (void *)r; }
void *t2(void *a){ long r = 0;
 pthread_mutex_lock(&m); r = r*4 + g; pthread_mutex_unlock(&m);
 pthread_mutex_lock(&m); while (g < 1) { TS if (pthread_cond_timedwait(&c,&m,&ts)) break; } if (g >= 1) g -= 1; else r = r*2 + 1; pthread_mutex_unlock(&m);
 return (void *)r; }
int main(){ pthread_t p[3]; void *r[3]; sem_init(&s,0,0); pthread_barrier_init(&bar,0,2);
 pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); r[0] = t0(0); pthread_join(p[1],&r[1]); pthread_join(p[2],&r[2]);
 dprintf(2, "OUT %d %d %d %ld %ld %ld\n", g, h, k, (long)r[0], (long)r[1], (long)r[2]); return 0; }
