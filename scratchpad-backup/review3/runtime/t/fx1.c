// Drepper's futex mutex (mutex2), NT threads incrementing a plain counter
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/futex.h>
#include <assert.h>
#ifndef NT
#define NT 2
#endif
atomic_int lk; int cnt;
static void fwait(atomic_int *a, int v){ syscall(SYS_futex, a, FUTEX_WAIT, v, 0, 0, 0); }
static void fwake(atomic_int *a, int n){ syscall(SYS_futex, a, FUTEX_WAKE, n, 0, 0, 0); }
static void lock(void){ int c = 0;
  if (atomic_compare_exchange_strong(&lk, &c, 1)) return;
  if (c != 2) c = atomic_exchange(&lk, 2);
  while (c != 0) { fwait(&lk, 2); c = atomic_exchange(&lk, 2); } }
static void unlock(void){ if (atomic_fetch_sub(&lk, 1) != 1) { atomic_store(&lk, 0); fwake(&lk, 1); } }
void *t(void *a){ lock(); cnt++; unlock(); return 0; }
int main(){ pthread_t p[NT]; for (int i=0;i<NT;i++) pthread_create(&p[i],0,t,0); for (int i=0;i<NT;i++) pthread_join(p[i],0); assert(cnt == NT); return 0; }
