/* With -cds-instrument-plain=false the pass dropped every plain store,
 * including atomic_init's: the second init(&g) went unseen, and the
 * fetch_add read the first round's 1 instead of 0.  Plain stores that may
 * write atomics (by TBAA type, or to objects that atomics access) are now
 * kept.  CFLAGS needs the runner to substitute @CDSPASS@ (the plugin must
 * be loaded with -Xclang -load for -mllvm to know the option). */
// CFLAGS: -Xclang -load -Xclang @CDSPASS@ -mllvm -cds-instrument-plain=false
// EXPECT: -x10 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
#include <stdatomic.h>
#include <pthread.h>
#include <assert.h>
struct S { atomic_int a; };
void *thr(void *a){ return 0; }
__attribute__((noinline)) void init(struct S *p){ atomic_init(&p->a, 0); }
__attribute__((noinline)) void use(struct S *p){ atomic_fetch_add(&p->a, 1); int v = atomic_load(&p->a); assert(v==1); }
struct S g;
int main(){
  pthread_t t; pthread_create(&t,0,thr,0);
  for (int i=0;i<2;i++){ init(&g); use(&g); }
  pthread_join(t,0);
  return 0;
}
