// Reduced from yb/util/rw_semaphore.h + yb/gutil/atomicops-internals-x86.h:
// CAS via inline asm (lock cmpxchg, invisible to CDSPass) followed by a plain
// volatile load ("NoBarrier_Load") of the same word.
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
typedef int Atomic32;
static inline Atomic32 cas(volatile Atomic32 *p, Atomic32 old, Atomic32 nv) {
  Atomic32 prev;
  __asm__ __volatile__("lock; cmpxchgl %1,%2" : "=a"(prev) : "q"(nv), "m"(*p), "0"(old) : "memory");
  return prev;
}
struct sem { volatile Atomic32 state; };
static void *thr(void *a) { return a; }
int main() {
  pthread_t t; pthread_create(&t, 0, thr, 0);   // model starts here
  struct sem *s = malloc(sizeof *s);
  s->state = 0;                                  // rw_semaphore(): state_(0), plain store
  cas(&s->state, 0, 1);                          // lock_shared
  Atomic32 cur = s->state;                         // unlock_shared: NoBarrier_Load
  if (cur != 1) { printf("load after asm CAS saw %d, expected 1\n", cur); abort(); }
  pthread_join(t, 0);
  return 0;
}
