// owner-tid lock: children created by two different parents store gettid() in an atomic
#define _GNU_SOURCE
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <assert.h>
atomic_int owner; atomic_int x; int cnt;
void *child(void *a){ int me = SELF;
  int e = 0;
  if (atomic_compare_exchange_strong(&owner, &e, me)) { cnt++; assert(atomic_load(&owner) == me); atomic_store(&owner, 0); }
  return 0; }
void *par(void *a){ pthread_t c; atomic_fetch_add(&x, 1); pthread_create(&c,0,child,0); pthread_join(c,0); return 0; }
int main(){ pthread_t p, q; pthread_create(&p,0,par,0); pthread_create(&q,0,par,0); pthread_join(p,0); pthread_join(q,0); return 0; }
