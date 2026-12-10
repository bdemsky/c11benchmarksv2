/* A mutex left locked by a finished thread, on its stack and in a freed
 * heap block over 64 KB; the next thread (on the reused stack) and the
 * next block of that size get a mutex at the same address.  forget_range
 * dropped mutex and condvar state only in blocks up to 64 KB, so the new
 * mutex was still held by the dead thread: a false deadlock in every
 * execution. */
// EXPECT: -x 20 => Number of buggy executions: 0
#include <pthread.h>
#include <stdlib.h>
#include <string.h>
struct Big { pthread_mutex_t m; char pad[100000]; };
__attribute__((noinline)) void first(pthread_mutex_t *m){ pthread_mutex_lock(m); }   /* left locked */
__attribute__((noinline)) void second(pthread_mutex_t *m){ pthread_mutex_lock(m); pthread_mutex_unlock(m); }
void *t1(void *a){
  struct Big *b = malloc(sizeof *b); memset(&b->m, 0, sizeof b->m); first(&b->m); free(b);
  pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; first(&m);
  return 0; }
void *t2(void *a){
  struct Big *b = malloc(sizeof *b); memset(&b->m, 0, sizeof b->m); second(&b->m); free(b);
  pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER; second(&m);
  return 0; }
int main(){ pthread_t a;
  pthread_create(&a, 0, t1, 0); pthread_join(a, 0);
  pthread_create(&a, 0, t2, 0); pthread_join(a, 0);
  return 0; }
