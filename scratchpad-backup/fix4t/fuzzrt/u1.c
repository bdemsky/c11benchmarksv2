#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <sys/mman.h>
#include <stdatomic.h>
#include <semaphore.h>
#define BUG(...) (fprintf(stderr, "BUG " __VA_ARGS__), abort())
struct R { pthread_mutex_t m; pthread_cond_t c; pthread_rwlock_t rw; sem_t s; atomic_int a; int plain; int ready; };
#define SZ (1<<20)
void *user(void *x){ struct R *r = x; pthread_mutex_lock(&r->m); r->plain++; r->ready=1; pthread_cond_signal(&r->c); pthread_mutex_unlock(&r->m);
  atomic_fetch_add(&r->a,1); pthread_rwlock_rdlock(&r->rw); pthread_rwlock_unlock(&r->rw); sem_post(&r->s); return 0; }
int main(){ pthread_t t;
  for (int k=0;k<4;k++){
    struct R *r = mmap((void*)0x700000000000UL, SZ, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS|(k?MAP_FIXED:0), -1, 0);
    if (r == MAP_FAILED) BUG("mmap\n");
    if (r->plain || atomic_load(&r->a)) BUG("fresh mapping not zero: a=%d\n", atomic_load(&r->a));
    sem_init(&r->s,0,0);
    if (pthread_mutex_trylock(&r->m)) BUG("round %d: fresh mutex is locked (stale state)\n", k);
    pthread_mutex_unlock(&r->m);
    if (pthread_rwlock_trywrlock(&r->rw)) BUG("round %d: fresh rwlock busy\n", k);
    pthread_rwlock_unlock(&r->rw);
    pthread_create(&t,0,user,r);
    pthread_mutex_lock(&r->m); while(!r->ready) pthread_cond_wait(&r->c,&r->m); pthread_mutex_unlock(&r->m);
    sem_wait(&r->s); pthread_join(t,0);
    if (atomic_load(&r->a)!=1) BUG("a\n");
    // leave everything "held", then drop the pages
    pthread_mutex_lock(&r->m); pthread_rwlock_wrlock(&r->rw); atomic_store(&r->a, 99);
    if (k==0) munmap(r, SZ);                       // then MAP_FIXED again
    else if (k==1) madvise(r, SZ, MADV_DONTNEED);  // then MAP_FIXED over it
    else if (k==2) { }                             // MAP_FIXED straight over the live mapping
  }
  return 0; }
