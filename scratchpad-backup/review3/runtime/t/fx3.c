// correct event: waiter re-checks via the futex word
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/futex.h>
atomic_int ready;
void *w(void *a){ while (!atomic_load(&ready)) syscall(SYS_futex, &ready, FUTEX_WAIT, 0, 0, 0, 0); return 0; }
int main(){ pthread_t p, q; pthread_create(&p,0,w,0); pthread_create(&q,0,w,0); atomic_store(&ready,1); syscall(SYS_futex, &ready, FUTEX_WAKE, 100, 0, 0, 0); pthread_join(p,0); pthread_join(q,0); return 0; }
