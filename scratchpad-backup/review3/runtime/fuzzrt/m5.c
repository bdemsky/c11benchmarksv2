// CAS/RMW/mutex/condvar/join mix with invariants, for -m -f -r
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdatomic.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
#ifndef NT
#define NT 3
#endif
#ifndef IT
#define IT 8
#endif
atomic_int cas_ctr, add_ctr, maxseen; atomic_long ptr; int plain; int turn; int qlen;
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; pthread_cond_t c = PTHREAD_COND_INITIALIZER;
void *w(void *a){ long id=(long)a; int lastseen = 0;
  for (int i=0;i<IT;i++){
    int e = atomic_load_explicit(&cas_ctr, memory_order_relaxed);
    while (!atomic_compare_exchange_weak_explicit(&cas_ctr,&e,e+1,memory_order_acq_rel,memory_order_relaxed)) ;
    int o = atomic_fetch_add_explicit(&add_ctr,1,memory_order_relaxed);
    if (o < lastseen) BUG("fetch_add went backwards %d < %d\n", o, lastseen); lastseen = o+1;
    int mx = atomic_load(&maxseen); while (mx < o && !atomic_compare_exchange_strong(&maxseen,&mx,o)) ;
    atomic_exchange(&ptr, id*1000+i);
    pthread_mutex_lock(&m); plain++; qlen++; pthread_cond_signal(&c); pthread_mutex_unlock(&m);
  }
  return 0; }
void *cons(void *a){ int got=0; pthread_mutex_lock(&m);
  while (got < NT*IT) { while (qlen==0) pthread_cond_wait(&c,&m); got += qlen; qlen=0; }
  pthread_mutex_unlock(&m); return 0; }
int main(){ pthread_t t[NT], k; pthread_create(&k,0,cons,0);
  for(long i=0;i<NT;i++) pthread_create(&t[i],0,w,(void*)i);
  for(long i=0;i<NT;i++) pthread_join(t[i],0);
  pthread_join(k,0);
  int a = atomic_load(&cas_ctr), b = atomic_load(&add_ctr);
  if (a != NT*IT) BUG("cas_ctr=%d\n", a); if (b != NT*IT) BUG("add_ctr=%d\n", b); if (plain != NT*IT) BUG("plain=%d\n", plain);
  int mx = atomic_load(&maxseen); if (mx != NT*IT-1) BUG("maxseen=%d\n", mx);
  return 0; }
