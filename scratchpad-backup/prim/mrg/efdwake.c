// Suspected tool problem: an eventfd write -> poll/read carries no happens-before
// edge in libmodel.  The shape of every GLib/Qt event-loop wakeup (GWakeup,
// QEventLoop::exit): main sets a flag (release) and writes the eventfd; the worker
// polls, reads the eventfd, then checks the flag (acquire).  Natively the worker
// always sees the flag after consuming the wakeup.  If the model lets it read the
// old value, the worker polls again with the wakeup consumed: a lost wakeup
// (runaway: the worker cycles through libmodel's poll slices forever).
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
	usleep(1000);
	atomic_store_explicit(&quit, 1, memory_order_release);
	uint64_t one = 1;
	write(efd, &one, sizeof one);
	pthread_join(t, NULL);
	printf("done\n");
	return 0;
}
