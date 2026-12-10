// [['wr', 'rd', 'rd'], ['rd', 'semt', 'rd']] sem0=0
// ref: dl=False outs=['OUT 0 1 4 0', 'OUT 0 1 4 1', 'OUT 0 1 4 7']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *dummy(void *a){ return 0; }
void *t0(void *a){ long r = 0;
 pthread_rwlock_wrlock(&rw); h += 1; pthread_rwlock_unlock(&rw);
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 return (void *)r; }
void *t1(void *a){ long r = 0;
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 r = r*2 + (sem_trywait(&s)==0);
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 return (void *)r; }
int main(){ pthread_t p[2]; void *r[2]; sem_init(&s,0,0);
 for (int i = 0; i < 11; i++) { pthread_t d; pthread_create(&d,0,dummy,0); pthread_join(d,0); }
 pthread_create(&p[0],0,t0,0); pthread_create(&p[1],0,t1,0); pthread_join(p[0],&r[0]); pthread_join(p[1],&r[1]);
 dprintf(2, "OUT %d %d %ld %ld\n", g, h, (long)r[0], (long)r[1]); return 0; }
