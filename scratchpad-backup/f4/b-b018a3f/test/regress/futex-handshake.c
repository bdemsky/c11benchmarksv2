// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x100 => Number of buggy executions: 0
// A correct futex handshake (store, then wake; wait while the word is 0)
// must not be reported as a lost wakeup in -g, where a wait now ends only
// with a wake that follows its check of the word.
#include <pthread.h>
#include <stdatomic.h>
#include <linux/futex.h>
#include <sys/syscall.h>
#include <unistd.h>
#include <assert.h>
atomic_uint w; int data;
void *t(void *a) {
	data = 1;
	atomic_store_explicit(&w, 1, memory_order_release);
	syscall(SYS_futex, &w, FUTEX_WAKE_PRIVATE, 1, 0, 0, 0);
	return 0;
}
int main() {
	pthread_t a;
	pthread_create(&a, 0, t, 0);
	while (atomic_load_explicit(&w, memory_order_acquire) == 0)
		syscall(SYS_futex, &w, FUTEX_WAIT_PRIVATE, 0, 0, 0, 0);
	assert(data == 1);
	pthread_join(a, 0);
	return 0;
}
