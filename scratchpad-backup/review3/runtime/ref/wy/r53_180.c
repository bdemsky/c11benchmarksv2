// [['twaitp', 'trywr'], ['bc_in', 'trywr'], ['wr', 'inc']] sem0=0
// ref: dl=False outs=['OUT 1 1 0 2 2 0', 'OUT 1 3 0 0 2 0', 'OUT 1 3 0 2 0 0', 'OUT 1 5 0 0 0 0', 'OUT 2 1 0 5 2 0', 'OUT 2 3 0 1 2 0', 'OUT 2 3 0 5 0 0', 'OUT 2 5 0 1 0 0']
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
 pthread_mutex_lock(&m); while (g < 1) { TS if (pthread_cond_timedwait(&c,&m,&ts)) break; } if (g >= 1) g -= 1; else r = r*2 + 1; pthread_mutex_unlock(&m);
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 return (void *)r; }
void *t1(void *a){ long r = 0;
 pthread_mutex_lock(&m); g += 1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m);
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 return (void *)r; }
void *t2(void *a){ long r = 0;
 pthread_rwlock_wrlock(&rw); h += 1; pthread_rwlock_unlock(&rw);
 pthread_mutex_lock(&m); g += 1; pthread_mutex_unlock(&m);
 return (void *)r; }
int main(){ pthread_t p[3]; void *r[3]; sem_init(&s,0,0); pthread_barrier_init(&bar,0,2);
 pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); r[0] = t0(0); pthread_join(p[1],&r[1]); pthread_join(p[2],&r[2]);
 dprintf(2, "OUT %d %d %d %ld %ld %ld\n", g, h, k, (long)r[0], (long)r[1], (long)r[2]); return 0; }
