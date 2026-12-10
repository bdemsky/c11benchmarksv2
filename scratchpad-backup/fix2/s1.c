// stale mutex state at a reused address: thread stacks, and heap blocks over 64 KB
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
struct Big { pthread_mutex_t m; char pad[BIGSZ]; };
__attribute__((noinline)) void first(pthread_mutex_t *m){ pthread_mutex_lock(m); }   /* left locked */
__attribute__((noinline)) void second(pthread_mutex_t *m){ pthread_mutex_lock(m); pthread_mutex_unlock(m); }
void *t1(void *a){
#ifdef HEAP
  struct Big *b = malloc(sizeof *b); memset(&b->m, 0, sizeof b->m); first(&b->m); free(b);
#else
  pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; first(&m);
#endif
  return 0; }
void *t2(void *a){
#ifdef HEAP
  struct Big *b = malloc(sizeof *b); memset(&b->m, 0, sizeof b->m); second(&b->m); free(b);
#else
  pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; second(&m);
#endif
  return 0; }
int main(){ pthread_t a;
  pthread_create(&a, 0, t1, 0); pthread_join(a, 0);
  pthread_create(&a, 0, t2, 0); pthread_join(a, 0);
  return 0; }
