// [['wr', 'tryl', 'tryl'], ['bc_in', 'tryl']] sem0=1
// ref: dl=False outs=['OUT 3 1 1 1', 'OUT 3 1 3 0', 'OUT 5 1 0 1', 'OUT 5 1 1 0', 'OUT 7 1 0 0']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *t0(void *a){ long r = 0;
 pthread_rwlock_wrlock(&rw); h += 1; pthread_rwlock_unlock(&rw);
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 return (void *)r; }
void *t1(void *a){ long r = 0;
 pthread_mutex_lock(&m); g += 1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m);
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 return (void *)r; }
int main(){ pthread_t p[2]; void *r[2]; sem_init(&s,0,1);
 pthread_create(&p[1],0,t1,0); r[0] = t0(0); pthread_join(p[1],&r[1]);
 dprintf(2, "OUT %d %d %ld %ld\n", g, h, (long)r[0], (long)r[1]); return 0; }
