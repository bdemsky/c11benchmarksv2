/* DIAGNOSTIC ONLY (not a tool fix, not for results): makes poll()/ppoll()
 * behave like libmodel's epoll_wait (epoll.cc): poll with a zero timeout and,
 * while nothing is ready, call usleep(1), which libmodel intercepts and turns
 * into a model yield; a positive timeout counts down one unit per retry.
 * Used with LD_PRELOAD to see what blocks QGC after the poll() hang. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <poll.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
static int (*real_poll)(struct pollfd *, nfds_t, int);
static int (*real_ppoll)(struct pollfd *, nfds_t, const struct timespec *, const sigset_t *);
int poll(struct pollfd *fds, nfds_t n, int timeout) {
	if (!real_poll) real_poll = dlsym(RTLD_NEXT, "poll");
	for (;;) {
		int r = real_poll(fds, n, 0);
		if (r != 0 || timeout == 0) return r;
		usleep(1);
		if (timeout > 0) timeout--;
	}
}
int ppoll(struct pollfd *fds, nfds_t n, const struct timespec *ts, const sigset_t *sig) {
	if (!real_ppoll) real_ppoll = dlsym(RTLD_NEXT, "ppoll");
	long timeout = ts ? ts->tv_sec * 1000 + ts->tv_nsec / 1000000 : -1;
	struct timespec zero = { 0, 0 };
	for (;;) {
		int r = real_ppoll(fds, n, &zero, sig);
		if (r != 0 || timeout == 0) return r;
		usleep(1);
		if (timeout > 0) timeout--;
	}
}
