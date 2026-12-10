// EXPECT: -x20 => Total executions: 20
// EXPECT: -x20 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// TIMEOUT: 60
// A close-on-exec eventfd is not handed to a posix_spawn child, so it stays
// in the model (only descriptors a child can reach leave it, T12): its
// write still synchronizes with the poll and read that consume it, so the
// woken worker sees the flag (fd-eventfd-wakeup.c).
#include <poll.h>
#include <pthread.h>
#include <spawn.h>
#include <stdatomic.h>
#include <stdint.h>
#include <sys/eventfd.h>
#include <sys/wait.h>
#include <unistd.h>
extern char **environ;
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
	char *argv[] = { "/bin/true", NULL };
	pid_t pid;
	if (posix_spawn(&pid, "/bin/true", NULL, NULL, argv, environ) == 0)
		waitpid(pid, NULL, 0);
	atomic_store_explicit(&quit, 1, memory_order_release);
	uint64_t one = 1;
	write(efd, &one, sizeof one);
	pthread_join(t, NULL);
	return 0;
}
