// EXPECT: -x20 => Total executions: 20
// EXPECT: -x20 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// TIMEOUT: 60
// An eventfd write -> poll/read carried no happens-before: the woken
// worker consumed the wakeup, read the old flag and polled forever (the
// shape of GLib's and Qt's event-loop wakeups).  It ran away in about half
// of the -x1 runs.
#include <poll.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/eventfd.h>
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
	efd = eventfd(0, EFD_NONBLOCK);
	pthread_t t; pthread_create(&t, NULL, worker, NULL);
	
	atomic_store_explicit(&quit, 1, memory_order_release);
	uint64_t one = 1;
	write(efd, &one, sizeof one);
	pthread_join(t, NULL);
	printf("done\n");
	return 0;
}
