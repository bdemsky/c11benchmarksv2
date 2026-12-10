// [['rd', 'trywr', 'rd'], ['wr', 'inc', 'trywr']] sem0=0
// ref: dl=False outs=['OUT 1 1 7 2', 'OUT 1 3 18 0', 'OUT 1 3 3 2', 'OUT 1 3 6 2', 'OUT 1 3 7 0', 'OUT 1 3 9 0', 'OUT 1 5 14 0', 'OUT 1 5 2 0', 'OUT 1 5 3 0', 'OUT 1 5 5 0', 'OUT 1 5 6 0', 'OUT 1 5 8 0']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *t0(void *a){ long r = 0;
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 return (void *)r; }
void *t1(void *a){ long r = 0;
 pthread_rwlock_wrlock(&rw); h += 1; pthread_rwlock_unlock(&rw);
 pthread_mutex_lock(&m); g += 1; pthread_mutex_unlock(&m);
 if (pthread_rwlock_trywrlock(&rw)==0) { h += 2; pthread_rwlock_unlock(&rw); } else r = r*3 + 2;
 return (void *)r; }
int main(){ pthread_t p[2]; void *r[2]; sem_init(&s,0,0);
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_join(p[0],&r[0]); pthread_join(p[1],&r[1]);
 dprintf(2, "OUT %d %d %ld %ld\n", g, h, (long)r[0], (long)r[1]); return 0; }
