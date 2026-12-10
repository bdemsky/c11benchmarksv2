/* Waiting for file descriptors: poll, ppoll, select, pselect, epoll_wait,
 * epoll_pwait, epoll_pwait2.
 *
 * Under the model only one thread runs at a time, so a thread that blocks
 * in the kernel waiting for a descriptor blocks every thread, including
 * the one that would make it ready (GLib's and Qt's event loops wait in
 * ppoll and poll: every run hung in its first execution).  Instead, each
 * call asks the kernel with a zero timeout.  If nothing is ready and the
 * timeout is not zero, the thread sleeps as a model thread (THREAD_SLEEP),
 * which lets the other threads run, and asks again:
 *  - fuzzing mode: a sleep lasts POLL_SLICE_NS of real time, and the call
 *    returns 0 once its timeout has passed on the real clock;
 *  - -g: time is abstract, and a sleeping thread runs again only when no
 *    other thread can (TrustDriver::selectThread wakes the thread that has
 *    slept longest), so the result depends on the execution, not on the
 *    clock.  A finite timeout then expires, unless it would repeat the
 *    thread's previous timeout with no write in between (trust.h): then,
 *    as with an infinite timeout, the thread sleeps again until a
 *    descriptor is ready.  A thread that waits forever is blocked once it
 *    passes the per-thread event bound (-b), and the execution counts as
 *    cut off.
 * The descriptor state is the kernel's, so -g replays agree only as long
 * as it depends on what the program does (pipes, eventfds), not on the
 * outside world. */
#include <dlfcn.h>
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <string.h>
#include <sys/epoll.h>
#include <sys/select.h>
#include <time.h>
#include <unistd.h>

#include "common.h"
#include "model.h"
#include "threads-model.h"
#include "trust.h"
#include "cmodelint.h"

#define POLL_SLICE_NS 1000000	/* fuzzing: how long a sleep between checks lasts */

static void *real_fn(const char *name)
{
	return dlsym(RTLD_NEXT, name);
}

/** Is the caller a model thread (rather than the model itself, or code
 *  that runs before the model exists)? */
static bool modelled()
{
	return model && !GET_MODEL_FLAG && thread_current() != NULL;
}

static uint64_t mono_ns()
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return (uint64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}

static int64_t ts_to_ns(const struct timespec *t)
{
	return t ? (int64_t)t->tv_sec * 1000000000 + t->tv_nsec : -1;
}

/** Wait until probe() (the call with a zero timeout) returns non-zero, or
 *  the timeout expires (timeout_ns < 0: never; 0 is handled by the
 *  callers).  loc identifies the call for repeated-timeout detection. */
template<typename Probe>
static int wait_ready(Probe probe, int64_t timeout_ns, const void *loc)
{
	uint64_t start = mono_ns();
	int mark = trust ? trust_timeout_mark() : 0;
	while (true) {
		if (trust && trust->spinOverBound(thread_current_id())) {
			/* waits on the kernel, not on model memory: not checkable */
			cds_block_region(BLOCK_NONE);
			cds_assume(0, "poll (waits forever)");
		}
		struct timespec slice = { 0, POLL_SLICE_NS };
		nanosleep(&slice, NULL);	/* the model's THREAD_SLEEP (sleeps.cc) */
		int r = probe();
		if (r != 0)
			return r;
		if (trust) {
			if (timeout_ns > 0 && !trust->timeoutRepeats(thread_current_id(), loc, mark)) {
				trust->noteTimeout(thread_current_id(), loc);
				return 0;
			}
		} else if (timeout_ns > 0 && mono_ns() - start >= (uint64_t)timeout_ns)
			return 0;
	}
}

extern "C" int poll(struct pollfd *fds, nfds_t n, int timeout)
{
	static int (*real)(struct pollfd *, nfds_t, int);
	if (!real)
		real = (int (*)(struct pollfd *, nfds_t, int))real_fn("poll");
	if (!modelled())
		return real(fds, n, timeout);
	auto probe = [&]() { return real(fds, n, 0); };
	int r = probe();
	if (r != 0 || timeout == 0)
		return r;
	return wait_ready(probe, timeout < 0 ? -1 : (int64_t)timeout * 1000000, fds);
}

extern "C" int ppoll(struct pollfd *fds, nfds_t n, const struct timespec *tmo,
		const sigset_t *sigmask)
{
	static int (*real)(struct pollfd *, nfds_t, const struct timespec *, const sigset_t *);
	if (!real)
		real = (int (*)(struct pollfd *, nfds_t, const struct timespec *, const sigset_t *))real_fn("ppoll");
	if (!modelled())
		return real(fds, n, tmo, sigmask);
	struct timespec zero = { 0, 0 };
	auto probe = [&]() { return real(fds, n, &zero, sigmask); };
	int r = probe();
	int64_t t = ts_to_ns(tmo);
	if (r != 0 || t == 0)
		return r;
	return wait_ready(probe, t, fds);
}

/* fortified programs (_FORTIFY_SOURCE) call these */
extern "C" int __poll_chk(struct pollfd *fds, nfds_t n, int timeout, size_t fdslen)
{
	return poll(fds, n, timeout);
}

extern "C" int __ppoll_chk(struct pollfd *fds, nfds_t n, const struct timespec *tmo,
		const sigset_t *sigmask, size_t fdslen)
{
	return ppoll(fds, n, tmo, sigmask);
}

/* select and pselect overwrite the sets: every probe starts from the
 * caller's sets. */
struct fdsets {
	fd_set r, w, e;
	fd_set *pr, *pw, *pe;
	fdsets(fd_set *a, fd_set *b, fd_set *c) : pr(a), pw(b), pe(c) {
		if (a) r = *a;
		if (b) w = *b;
		if (c) e = *c;
	}
	void restore() {
		if (pr) *pr = r;
		if (pw) *pw = w;
		if (pe) *pe = e;
	}
};

extern "C" int select(int nfds, fd_set *rd, fd_set *wr, fd_set *ex, struct timeval *tv)
{
	static int (*real)(int, fd_set *, fd_set *, fd_set *, struct timeval *);
	if (!real)
		real = (int (*)(int, fd_set *, fd_set *, fd_set *, struct timeval *))real_fn("select");
	if (!modelled())
		return real(nfds, rd, wr, ex, tv);
	fdsets saved(rd, wr, ex);
	auto probe = [&]() {
		struct timeval zero = { 0, 0 };
		saved.restore();
		return real(nfds, rd, wr, ex, &zero);
	};
	int r = probe();
	int64_t t = tv ? (int64_t)tv->tv_sec * 1000000000 + (int64_t)tv->tv_usec * 1000 : -1;
	if (r != 0 || t == 0)
		return r;
	r = wait_ready(probe, t, &saved);
	if (r == 0 && tv)
		tv->tv_sec = tv->tv_usec = 0;	/* Linux: the time not slept */
	return r;
}

extern "C" int pselect(int nfds, fd_set *rd, fd_set *wr, fd_set *ex,
		const struct timespec *tmo, const sigset_t *sigmask)
{
	static int (*real)(int, fd_set *, fd_set *, fd_set *, const struct timespec *, const sigset_t *);
	if (!real)
		real = (int (*)(int, fd_set *, fd_set *, fd_set *, const struct timespec *, const sigset_t *))real_fn("pselect");
	if (!modelled())
		return real(nfds, rd, wr, ex, tmo, sigmask);
	fdsets saved(rd, wr, ex);
	struct timespec zero = { 0, 0 };
	auto probe = [&]() {
		saved.restore();
		return real(nfds, rd, wr, ex, &zero, sigmask);
	};
	int r = probe();
	int64_t t = ts_to_ns(tmo);
	if (r != 0 || t == 0)
		return r;
	return wait_ready(probe, t, &saved);
}

extern "C" int epoll_wait(int epfd, struct epoll_event *events, int maxevents, int timeout)
{
	static int (*real)(int, struct epoll_event *, int, int);
	if (!real)
		real = (int (*)(int, struct epoll_event *, int, int))real_fn("epoll_wait");
	if (!modelled())
		return real(epfd, events, maxevents, timeout);
	auto probe = [&]() { return real(epfd, events, maxevents, 0); };
	int r = probe();
	if (r != 0 || timeout == 0)
		return r;
	return wait_ready(probe, timeout < 0 ? -1 : (int64_t)timeout * 1000000, events);
}

extern "C" int epoll_pwait(int epfd, struct epoll_event *events, int maxevents, int timeout,
		const sigset_t *sigmask)
{
	static int (*real)(int, struct epoll_event *, int, int, const sigset_t *);
	if (!real)
		real = (int (*)(int, struct epoll_event *, int, int, const sigset_t *))real_fn("epoll_pwait");
	if (!modelled())
		return real(epfd, events, maxevents, timeout, sigmask);
	auto probe = [&]() { return real(epfd, events, maxevents, 0, sigmask); };
	int r = probe();
	if (r != 0 || timeout == 0)
		return r;
	return wait_ready(probe, timeout < 0 ? -1 : (int64_t)timeout * 1000000, events);
}

extern "C" int epoll_pwait2(int epfd, struct epoll_event *events, int maxevents,
		const struct timespec *tmo, const sigset_t *sigmask)
{
	static int (*real)(int, struct epoll_event *, int, const struct timespec *, const sigset_t *);
	if (!real)
		real = (int (*)(int, struct epoll_event *, int, const struct timespec *, const sigset_t *))real_fn("epoll_pwait2");
	if (!modelled())
		return real(epfd, events, maxevents, tmo, sigmask);
	struct timespec zero = { 0, 0 };
	auto probe = [&]() { return real(epfd, events, maxevents, &zero, sigmask); };
	int r = probe();
	int64_t t = ts_to_ns(tmo);
	if (r != 0 || t == 0)
		return r;
	return wait_ready(probe, t, events);
}
