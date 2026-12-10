// [['bc_in', 'sig_in', 'waitp'], ['sig_in', 'bc_in', 'bc_out']] sem0=0
// ref: dl=False outs=['OUT 3 0 0 0']
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER; sem_t s; pthread_rwlock_t rw = PTHREAD_RWLOCK_INITIALIZER;
int g, h;
void *t0(void *a){ long r = 0;
 pthread_mutex_lock(&m); g += 1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m);
 pthread_mutex_lock(&m); g += 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 pthread_mutex_lock(&m); while (g < 1) pthread_cond_wait(&c,&m); g -= 1; pthread_mutex_unlock(&m);
 return (void *)r; }
void *t1(void *a){ long r = 0;
 pthread_mutex_lock(&m); g += 1; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
 pthread_mutex_lock(&m); g += 1; pthread_cond_broadcast(&c); pthread_mutex_unlock(&m);
 pthread_cond_broadcast(&c);
 return (void *)r; }
int main(){ pthread_t p[2]; void *r[2]; sem_init(&s,0,0);
 pthread_create(&p[1],0,t1,0); r[0] = t0(0); pthread_join(p[1],&r[1]);
 dprintf(2, "OUT %d %d %ld %ld\n", g, h, (long)r[0], (long)r[1]); return 0; }
