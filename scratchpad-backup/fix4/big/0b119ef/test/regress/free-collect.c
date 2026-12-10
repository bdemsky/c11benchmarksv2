/* Memory-bounded mode (-m) with freed memory: forget_range dropped a
 * freed location's lists but left its actions in action_trace, and
 * collectActions then crashed in removeAction (it indexed an empty
 * per-thread vector created for the location, and erased list nodes of
 * deleted lists).  The mutex and condition variable in the block exercise
 * the unlock/wait lists keyed by address; the block only loaded has a
 * converted store with no node in the modification-order graph. */
// EXPECT: -x200 -m 1 -f 1 => Number of buggy executions: 0
// EXPECT: -x200 -m 1 -f 1 -r => Number of buggy executions: 0
// EXPECT: -x100 -m 20 -f 13 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <assert.h>
struct S { pthread_mutex_t m; pthread_cond_t c; atomic_int r; int d; };
atomic_int g;
void *t(void *a){
  for(int i=0;i<150;i++){
    atomic_int *p = malloc(sizeof(atomic_int)); atomic_store(p,i); atomic_fetch_add(p,1); atomic_load(p); free(p);
    atomic_int *q = malloc(sizeof(atomic_int)); *(int *)q = i; (void)atomic_load(q); free(q);
    if (i % 3 == 0) {
      struct S *s = malloc(sizeof *s); pthread_mutex_init(&s->m,0); pthread_cond_init(&s->c,0); atomic_init(&s->r,1);
      pthread_mutex_lock(&s->m); s->d=i; pthread_cond_signal(&s->c); pthread_mutex_unlock(&s->m);
      atomic_fetch_add(&s->r,1); assert(atomic_load(&s->r)==2);
      pthread_mutex_destroy(&s->m); free(s);
    }
    atomic_fetch_add(&g,1);
  }
  return 0; }
int main(){ pthread_t a,b; pthread_create(&a,0,t,0); pthread_create(&b,0,t,0); pthread_join(a,0); pthread_join(b,0); return 0; }
