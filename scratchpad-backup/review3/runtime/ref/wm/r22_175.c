// [['trywr', 'semp'], ['rd', 'semt'], ['wr', 'tryl']] sem0=0
// ref: dl=False outs=['OUT 2 1 2 0 0', 'OUT 2 1 2 1 0', 'OUT 2 1 2 2 0', 'OUT 2 1 2 3 0', 'OUT 2 3 0 0 0', 'OUT 2 3 0 1 0', 'OUT 2 3 0 2 0', 'OUT 2 3 0 3 0', 'OUT 2 3 0 4 0', 'OUT 2 3 0 5 0', 'OUT 2 3 0 6 0', 'OUT 2 3 0 7 0']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *t0(void *a){ long r = 0;
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 sem_post(&s);
 return (void *)r; }
void *t1(void *a){ long r = 0;
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 r = r*2 + (sem_trywait(&s)==0);
 return (void *)r; }
void *t2(void *a){ long r = 0;
 pthread_rwlock_wrlock(&rw); h += 1; pthread_rwlock_unlock(&rw);
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 return (void *)r; }
int main(){ pthread_t p[3]; void *r[3]; sem_init(&s,0,0);
 pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); r[0] = t0(0); pthread_join(p[1],&r[1]); pthread_join(p[2],&r[2]);
 dprintf(2, "OUT %d %d %ld %ld %ld\n", g, h, (long)r[0], (long)r[1], (long)r[2]); return 0; }
