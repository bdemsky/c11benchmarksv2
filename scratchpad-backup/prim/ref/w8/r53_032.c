// [['trywr', 'sig_in'], ['rd', 'rd'], ['trywr', 'tryl']] sem0=1
// ref: dl=False outs=['OUT 1 0 2 0 5', 'OUT 1 2 0 0 5', 'OUT 1 2 0 2 5', 'OUT 1 2 0 8 5', 'OUT 1 2 2 0 1', 'OUT 1 2 2 2 1', 'OUT 1 2 2 8 1', 'OUT 1 4 0 0 1', 'OUT 1 4 0 10 1', 'OUT 1 4 0 16 1', 'OUT 1 4 0 2 1', 'OUT 1 4 0 4 1', 'OUT 1 4 0 8 1', 'OUT 3 0 2 0 2', 'OUT 3 2 0 0 2', 'OUT 3 2 0 2 2', 'OUT 3 2 0 8 2', 'OUT 3 2 2 0 0', 'OUT 3 2 2 2 0', 'OUT 3 2 2 8 0', 'OUT 3 4 0 0 0', 'OUT 3 4 0 10 0', 'OUT 3 4 0 16 0', 'OUT 3 4 0 2 0', 'OUT 3 4 0 4 0', 'OUT 3 4 0 8 0']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *t0(void *a){ long r = 0;
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 pthread_mutex_lock(&m); g += 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 return (void *)r; }
void *t1(void *a){ long r = 0;
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 return (void *)r; }
void *t2(void *a){ long r = 0;
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 return (void *)r; }
int main(){ pthread_t p[3]; void *r[3]; sem_init(&s,0,1);
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); pthread_join(p[0],&r[0]); pthread_join(p[1],&r[1]); pthread_join(p[2],&r[2]);
 dprintf(2, "OUT %d %d %ld %ld %ld\n", g, h, (long)r[0], (long)r[1], (long)r[2]); return 0; }
