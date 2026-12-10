/* T8 (QGroundControl, QObject::~QObject): a relaxed 8-byte atomic load
 * returned 0x100000001, a value never stored.  The Qt pattern: a 4-byte
 * atomic ref count next to other data (QBasicAtomicInt in a private
 * object), last written plainly, freed; the block is reused for an
 * 8-byte atomic pointer (QAtomicPointer signalVector), initialized
 * plainly and loaded relaxed.  forget_range skipped the plainly written
 * ref count (fix: decide by the model maps), so the load could read the
 * old ref count's stores, and the converted plain store of the 4-byte
 * ref count held 8 bytes, 0x100000001 (fix: convert at the access's
 * width).  Before both fixes: 204 of 300 executions read 0x1, 0x2 or
 * 0x100000001. */
// EXPECT: -x300 => Number of buggy executions: 0
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <stdio.h>
#include <stdint.h>
#include <sched.h>
struct A { atomic_int ref; int flags; char pad[48]; };
struct B { _Atomic(void *) sv; char pad[56]; };
__attribute__((noinline)) void plain_int(int *p, int v){ *p = v; }
__attribute__((noinline)) void plain_ptr(void **p, void *v){ *p = v; }
void *t(void *arg){
  int n = (int)(long)arg;
  for (int i = 0; i < n; i++) sched_yield();
  if (n == 0) {
    struct A *a = malloc(sizeof *a);
    plain_int((int *)&a->ref, 1); a->flags = 1;
    atomic_fetch_add_explicit(&a->ref, 1, memory_order_relaxed);
    atomic_fetch_sub_explicit(&a->ref, 1, memory_order_acq_rel);
#if 1 /* destructor-style plain store */
    plain_int((int *)&a->ref, 1);
#endif
    free(a);
  } else {
    struct B *b = malloc(sizeof *b);
    plain_ptr((void **)&b->sv, NULL);
    void *v = atomic_load_explicit(&b->sv, memory_order_relaxed);
    if (v != NULL) { fprintf(stderr, "STALE %p\n", v); abort(); }
    free(b);
  }
  return 0; }
int main(){ pthread_t a, b;
  pthread_create(&a,0,t,(void*)0L); pthread_create(&b,0,t,(void*)6L);
  pthread_join(a,0); pthread_join(b,0); return 0; }
