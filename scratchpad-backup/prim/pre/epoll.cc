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
 * Readability of pipes and eventfds made by model threads is not asked of
 * the kernel: it is an acquire load of the descriptor's channel word
 * (pipe.cc), so the answer is an event of the execution, the same in -g
 * replays, and synchronizes with the write that made the descriptor ready.
 * In -g, a poll or select that waits only for such descriptors blocks the
 * thread when they are not ready (a later write revisits the loads), or
 * times out (a repeated timeout blocks), like a futex wait.  Other
 * descriptor state is the kernel's, so -g replays agree only as long as it
 * does not depend on the outside world.  epoll asks the kernel. */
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
#include "fdmodel.h"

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

/** The kernel's answer r for fds, with the readability of modelled read
 *  ends replaced by the model's.  *only: every descriptor is one. */
static int poll_adjust(struct pollfd *fds, nfds_t n, int r, bool *only)
{
	if (r < 0)
		return r;
	bool all = true;
	cds_block_region(BLOCK_PRIM);
	for (nfds_t i = 0;i < n;i++) {
		if (fds[i].fd < 0)
			continue;
		int m = fdm_readable(fds[i].fd);
		if (m < 0) {
			all = false;
			continue;
		}
		short ev = fds[i].revents & ~(POLLIN | POLLRDNORM | POLLHUP);
		if (m & FDM_IN)
			ev |= fds[i].events & (POLLIN | POLLRDNORM);
		if (m & FDM_HUP)
			ev |= POLLHUP;
		fds[i].revents = ev;
	}
	if (only)
		*only = all;
	int k = 0;
	for (nfds_t i = 0;i < n;i++)
		if (fds[i].fd >= 0 && fds[i].revents)
			k++;
	return k;
}

/** -g, nothing ready and every descriptor modelled: the loads of the
 *  channel words decide.  Block (no timeout), or time out unless the
 *  timeout would repeat (trust_timeout blocks then). */
static int trust_fd_wait(bool forever, const void *loc, int mark, const char *pos)
{
	if (forever)
		cds_assume(0, pos);
	trust_timeout(loc, mark, pos);
	return 0;
}

extern "C" int poll(struct pollfd *fds, nfds_t n, int timeout)
{
	static int (*real)(struct pollfd *, nfds_t, int);
	if (!real)
		real = (int (*)(struct pollfd *, nfds_t, int))real_fn("poll");
	if (!modelled())
		return real(fds, n, timeout);
	bool only = false;
	auto probe = [&]() { return poll_adjust(fds, n, real(fds, n, 0), &only); };
	int mark = trust && timeout != 0 ? trust_timeout_mark() : 0;
	int r = probe();
	if (r != 0 || timeout == 0)
		return r;
	if (trust && only)
		return trust_fd_wait(timeout < 0, fds, mark, "poll (waits)");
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
	bool only = false;
	auto probe = [&]() { return poll_adjust(fds, n, real(fds, n, &zero, sigmask), &only); };
	int64_t t = ts_to_ns(tmo);
	int mark = trust && t != 0 ? trust_timeout_mark() : 0;
	int r = probe();
	if (r != 0 || t == 0)
		return r;
	if (trust && only)
		return trust_fd_wait(t < 0, fds, mark, "ppoll (waits)");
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
	/** The kernel's answer k, with the readability of modelled read ends
	 *  replaced by the model's; only: every descriptor is one. */
	int adjust(int nfds, int k, bool *only) {
		if (k < 0)
			return k;
		bool all = true;
		cds_block_region(BLOCK_PRIM);
		for (int fd = 0;fd < nfds && fd < FD_SETSIZE;fd++) {
			bool inr = pr && FD_ISSET(fd, &r);
			if ((pw && FD_ISSET(fd, &w)) || (pe && FD_ISSET(fd, &e)))
				all = false;
			if (!inr)
				continue;
			int m = fdm_readable(fd);
			if (m < 0) {
				all = false;
				continue;
			}
			bool was = FD_ISSET(fd, pr), now = m != 0;
			if (was && !now) {
				FD_CLR(fd, pr);
				k--;
			} else if (!was && now) {
				FD_SET(fd, pr);
				k++;
			}
		}
		*only = all;
		return k;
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
	bool only = false;
	auto probe = [&]() {
		struct timeval zero = { 0, 0 };
		saved.restore();
		return saved.adjust(nfds, real(nfds, rd, wr, ex, &zero), &only);
	};
	int64_t t = tv ? (int64_t)tv->tv_sec * 1000000000 + (int64_t)tv->tv_usec * 1000 : -1;
	int mark = trust && t != 0 ? trust_timeout_mark() : 0;
	int r = probe();
	if (r != 0 || t == 0)
		return r;
	if (trust && only)
		r = trust_fd_wait(t < 0, &saved, mark, "select (waits)");
	else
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
	bool only = false;
	auto probe = [&]() {
		saved.restore();
		return saved.adjust(nfds, real(nfds, rd, wr, ex, &zero, sigmask), &only);
	};
	int64_t t = ts_to_ns(tmo);
	int mark = trust && t != 0 ? trust_timeout_mark() : 0;
	int r = probe();
	if (r != 0 || t == 0)
		return r;
	if (trust && only)
		return trust_fd_wait(t < 0, &saved, mark, "pselect (waits)");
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
