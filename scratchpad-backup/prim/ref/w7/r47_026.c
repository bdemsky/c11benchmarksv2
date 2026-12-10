// [['trywr', 'inc', 'trywr'], ['trywr', 'rd', 'rd']] sem0=1
// ref: dl=False outs=['OUT 1 2 2 26', 'OUT 1 2 8 8', 'OUT 1 4 0 26', 'OUT 1 4 0 28', 'OUT 1 4 0 34', 'OUT 1 4 2 10', 'OUT 1 4 2 16', 'OUT 1 4 2 8', 'OUT 1 6 0 10', 'OUT 1 6 0 12', 'OUT 1 6 0 16', 'OUT 1 6 0 18', 'OUT 1 6 0 24', 'OUT 1 6 0 8']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *t0(void *a){ long r = 0;
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 pthread_mutex_lock(&m); g += 1; pthread_mutex_unlock(&m);
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 return (void *)r; }
void *t1(void *a){ long r = 0;
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 return (void *)r; }
int main(){ pthread_t p[2]; void *r[2]; sem_init(&s,0,1);
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_join(p[0],&r[0]); pthread_join(p[1],&r[1]);
 dprintf(2, "OUT %d %d %ld %ld\n", g, h, (long)r[0], (long)r[1]); return 0; }
