// EXPECT: -g => Deadlock detected
// EXPECT: -x200 => Deadlock detected
// The waker changes the futex word but never calls FUTEX_WAKE: a waiter
// that checked the word before the store sleeps forever.  -g treated
// wakes as no-ops (any later store to the word ended the wait), so it
// missed the lost wakeup that fuzzing finds.
#include <pthread.h>
#include <stdatomic.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
atomic_uint w;
void *t(void *a) { syscall(SYS_futex, &w, FUTEX_WAIT_PRIVATE, 0, 0, 0, 0); return 0; }
int main() {
	pthread_t a;
	pthread_create(&a, 0, t, 0);
	atomic_store(&w, 1);
	pthread_join(a, 0);
	return 0;
}
