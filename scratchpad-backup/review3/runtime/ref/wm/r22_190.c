// [['tryl'], ['tryl', 'tryl'], ['waitp', 'rd']] sem0=1
// ref: dl=True outs=['OUT 1 0 0 3 0', 'OUT 1 0 1 1 0', 'OUT 3 0 0 1 0', 'OUT 3 0 1 0 0', 'OUT 5 0 0 0 0']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *t0(void *a){ long r = 0;
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 return (void *)r; }
void *t1(void *a){ long r = 0;
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 if (pthread_mutex_trylock(&m)==0) { g += 2; pthread_mutex_unlock(&m); } else r = r*2 + 1;
 return (void *)r; }
void *t2(void *a){ long r = 0;
 pthread_mutex_lock(&m); while (g < 1) pthread_cond_wait(&c,&m); g -= 1; pthread_mutex_unlock(&m);
 pthread_rwlock_rdlock(&rw); r = r*3 + h; pthread_rwlock_unlock(&rw);
 return (void *)r; }
int main(){ pthread_t p[3]; void *r[3]; sem_init(&s,0,1);
 pthread_create(&p[1],0,t1,0); pthread_create(&p[2],0,t2,0); r[0] = t0(0); pthread_join(p[1],&r[1]); pthread_join(p[2],&r[2]);
 dprintf(2, "OUT %d %d %ld %ld %ld\n", g, h, (long)r[0], (long)r[1], (long)r[2]); return 0; }
