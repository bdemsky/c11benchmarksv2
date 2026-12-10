// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x50 => Number of buggy executions: 0
// TIMEOUT: 120
// -g: two wakers and one waiter, which re-checks the count through the
// futex word: correct.  The wakes were release stores to the futex's wake
// word, unordered with each other, and the deadlock check took a waiter
// that saw one of them as having seen the latest: a false deadlock (review
// round 3, finding 2).  A wake is now an acq_rel exchange.
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/futex.h>
atomic_int cnt;
void *s(void *a){ atomic_fetch_add(&cnt, 1); syscall(SYS_futex, &cnt, FUTEX_WAKE, 1, 0, 0, 0); return 0; }
int main(){ pthread_t p, q; pthread_create(&p,0,s,0); pthread_create(&q,0,s,0);
  int v; while ((v = atomic_load(&cnt)) < 2) syscall(SYS_futex, &cnt, FUTEX_WAIT, v, 0, 0, 0);
  pthread_join(p,0); pthread_join(q,0); return 0; }
