#include <pthread.h>
#include <stdatomic.h>
#include <assert.h>
#include <sched.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_uint w;
void *t(void *a){ syscall(SYS_futex, &w, FUTEX_WAIT_PRIVATE, 0, 0, 0, 0); return 0; }
int main(){ pthread_t a; pthread_create(&a,0,t,0);
 for (int i = 0; i < 3; i++) sched_yield();
 long r1 = syscall(SYS_futex, &w, FUTEX_WAKE_PRIVATE, 1, 0, 0, 0);
 long r2 = syscall(SYS_futex, &w, FUTEX_WAKE_PRIVATE, 1, 0, 0, 0);
 assert(r1 + r2 <= 1);
 if (r1 + r2 == 0) { atomic_store(&w, 1); syscall(SYS_futex, &w, FUTEX_WAKE_PRIVATE, 1, 0, 0, 0); }
 pthread_join(a,0); return 0; }
