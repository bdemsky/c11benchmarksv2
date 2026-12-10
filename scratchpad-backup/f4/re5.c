// an rwlock initialised twice at one address (fuzzing): data it protects must not race
#include <pthread.h>
#include <stdlib.h>
#include <stdio.h>
#include <assert.h>
pthread_rwlock_t grw; int v; int inside;
void *t(void *a){ pthread_rwlock_t *rw = a;
  pthread_rwlock_wrlock(rw); inside = 1; v++; inside = 0; pthread_rwlock_unlock(rw); return 0; }
void round_(pthread_rwlock_t *rw){ pthread_t p;
  pthread_rwlock_init(rw,0);
  pthread_create(&p,0,t,rw);
  pthread_rwlock_rdlock(rw); int r = v; assert(!inside); pthread_rwlock_unlock(rw);
  pthread_join(p,0);
  pthread_rwlock_destroy(rw);
}
int main(){
#ifdef HEAP
  for (int i = 0; i < 2; i++) { pthread_rwlock_t *rw = malloc(sizeof(*rw)); round_(rw); free(rw); }
#else
  round_(&grw); round_(&grw);
#endif
  return 0; }
