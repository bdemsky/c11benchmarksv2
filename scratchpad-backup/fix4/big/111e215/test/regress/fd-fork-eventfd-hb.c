// EXPECT: -x20 => Total executions: 20
// EXPECT: -x20 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
// TIMEOUT: 60
// After a fork every eventfd leaves the channel model (the child could use
// it, T12): the kernel answers poll and read.  Its reads and writes are
// still RMWs of the channel word, so the wakeup the main thread writes
// synchronizes with the worker's read and the worker sees the flag
// (fd-eventfd-wakeup.c); without that the worker polled forever.  -g:
// the kernel's answers make replays diverge (pruned), not bugs.
#include <poll.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <sys/eventfd.h>
#include <sys/wait.h>
#include <unistd.h>
static atomic_int quit;
static int efd;
static void *worker(void *p) {
	while (!atomic_load_explicit(&quit, memory_order_acquire)) {
		struct pollfd pfd = { efd, POLLIN, 0 };
		poll(&pfd, 1, -1);
		uint64_t v;
		if (pfd.revents & POLLIN)
			read(efd, &v, sizeof v);
	}
	return NULL;
}
int main(void) {
	efd = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
	pthread_t t; pthread_create(&t, NULL, worker, NULL);
	pid_t pid = fork();
	if (pid == 0)
		_exit(0);
	waitpid(pid, NULL, 0);
	atomic_store_explicit(&quit, 1, memory_order_release);
	uint64_t one = 1;
	write(efd, &one, sizeof one);
	pthread_join(t, NULL);
	return 0;
}
