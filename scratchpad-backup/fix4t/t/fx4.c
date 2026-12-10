// two wakers, one waiter: correct (the waiter re-checks the count through the futex word)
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
