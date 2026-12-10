#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <stdatomic.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
#define NT 3
#define ROUNDS 3
pthread_barrier_t bar; atomic_int serial[ROUNDS]; int plain[ROUNDS];
pthread_once_t once = PTHREAD_ONCE_INIT; int inited; atomic_int ninit;
void init(void){ atomic_fetch_add(&ninit,1); usleep(1000); sched_yield(); inited = 42; }
void *thr(void *a){
  pthread_once(&once, init); if (inited != 42) BUG("once not done\n");
  for (int r=0;r<ROUNDS;r++){ int x = pthread_barrier_wait(&bar);
    if (x == PTHREAD_BARRIER_SERIAL_THREAD) { atomic_fetch_add(&serial[r],1); plain[r]++; } else if (x) BUG("barrier rc %d\n", x); }
  return 0; }
struct S { pthread_rwlock_t rw; long v; };
void *user(void *a){ struct S *s = a; pthread_rwlock_wrlock(&s->rw); s->v++; pthread_rwlock_unlock(&s->rw);
  pthread_rwlock_rdlock(&s->rw); long v = s->v; (void)v; pthread_rwlock_unlock(&s->rw); return 0; }
int main(){ pthread_t t[NT]; pthread_barrier_init(&bar,0,NT);
  for(long i=0;i<NT;i++) pthread_create(&t[i],0,thr,(void*)i);
  for(long i=0;i<NT;i++) pthread_join(t[i],0);
  if (atomic_load(&ninit)!=1) BUG("init ran %d times\n", atomic_load(&ninit));
  for (int r=0;r<ROUNDS;r++) if (atomic_load(&serial[r])!=1) BUG("round %d serial %d\n", r, atomic_load(&serial[r]));
  pthread_barrier_destroy(&bar);
  // rwlock on reused heap memory
  for (int k=0;k<4;k++){ struct S *s = malloc(sizeof *s); memset(s, 0xff, sizeof *s);
    if (k&1) { pthread_rwlock_t z = PTHREAD_RWLOCK_INITIALIZER; s->rw = z; } else pthread_rwlock_init(&s->rw, 0);
    s->v = 0; pthread_t u[2]; for (int i=0;i<2;i++) pthread_create(&u[i],0,user,s); for (int i=0;i<2;i++) pthread_join(u[i],0);
    if (s->v != 2) BUG("v=%ld\n", s->v);
    pthread_rwlock_destroy(&s->rw); free(s); }
  return 0; }
