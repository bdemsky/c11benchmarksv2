// primitives re-initialised at the same address (a stack frame used twice)
#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
#include <assert.h>
struct S { pthread_rwlock_t rw; pthread_mutex_t m; pthread_cond_t c; pthread_barrier_t b; pthread_once_t o; int v, go; };
static void ini(void){}
void *t(void *a){ struct S *s = a;
  pthread_barrier_wait(&s->b);
  pthread_rwlock_wrlock(&s->rw); s->v++; pthread_rwlock_unlock(&s->rw);
  pthread_mutex_lock(&s->m); s->go = 1; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m);
  pthread_once(&s->o, ini);
  return 0; }
__attribute__((noinline)) int round_(void){ struct S s; pthread_t p;
  pthread_rwlock_init(&s.rw,0); pthread_mutex_init(&s.m,0); pthread_cond_init(&s.c,0); pthread_barrier_init(&s.b,0,2);
  s.o = PTHREAD_ONCE_INIT; s.v = 0; s.go = 0;
  pthread_create(&p,0,t,&s);
  pthread_barrier_wait(&s.b);
  pthread_rwlock_rdlock(&s.rw); int r = s.v; pthread_rwlock_unlock(&s.rw);
  pthread_mutex_lock(&s.m); while (!s.go) pthread_cond_wait(&s.c,&s.m); pthread_mutex_unlock(&s.m);
  pthread_once(&s.o, ini);
  pthread_join(p,0);
  pthread_rwlock_destroy(&s.rw); pthread_mutex_destroy(&s.m); pthread_cond_destroy(&s.c); pthread_barrier_destroy(&s.b);
  return r; }
int main(){ int a = round_(); int b = round_(); dprintf(2,"OUT %d %d\n",a,b); return 0; }
