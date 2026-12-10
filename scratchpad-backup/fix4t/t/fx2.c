// lost wakeup: the waiter checks 'ready' but waits on another word without re-checking under the futex
#include <pthread.h>
#include <stdatomic.h>
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/futex.h>
atomic_int ready, gate;
void *w(void *a){ if (!atomic_load(&ready)) syscall(SYS_futex, &gate, FUTEX_WAIT, 0, 0, 0, 0); return 0; }
int main(){ pthread_t p; pthread_create(&p,0,w,0); atomic_store(&ready,1); syscall(SYS_futex, &gate, FUTEX_WAKE, 1, 0, 0, 0); pthread_join(p,0); return 0; }
