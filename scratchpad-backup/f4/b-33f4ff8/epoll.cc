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
 *  - fuzzing mode: a sleep lasts POLL_SLICE_NS of virtual time, and the
 *    call returns 0 once its timeout has passed on the virtual clock
 *    (ModelExecution::vclock);
 *  - -g: time is abstract, and a sleeping thread runs again only when no
 *    other thread can (TrustDriver::selectThread wakes the thread that has
 *    slept longest), so the result depends on the execution, not on the
 *    clock.  A finite timeout then expires, unless the thread has timed
 *    out -T times in a row at this call site with no write in between
 *    (TrustDriver::timeoutCheck): then, as with an infinite timeout, the
 *    thread sleeps again until a descriptor is ready.  A thread that
 *    waits forever is blocked once it passes the per-thread event bound
 *    (-b), and the execution counts as cut off.  A call with nothing to
 *    wait for (no descriptors: the sleep idiom) is a sleep, a timed wait
 *    that always times out (trust_sleep_point).
 * Readability of pipes and eventfds made by model threads is not asked of
 * the kernel: it is an acquire load of the descriptor's channel word
 * (pipe.cc), so the answer is an event of the execution, the same in -g
 * replays, and synchronizes with the write that made the descriptor ready.
 * In -g, a poll or select that waits only for such descriptors blocks the
 * thread when they are not ready (a later write revisits the loads), or
 * times out (the same repeated-timeout rule), like a futex wait.  Other
 * descriptor state is the kernel's, so -g replays agree only as long as it
 * depends on what the program does, not on the outside world.  epoll asks
 * the kernel. */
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
	return model_now_ns(CLOCK_MONOTONIC);
}

static int64_t ts_to_ns(const struct timespec *t)
{
	return t ? (int64_t)t->tv_sec * 1000000000 + t->tv_nsec : -1;
}

int model_nanosleep(const struct timespec *rqtp, struct timespec *rmtp);

/** Wait until probe() (the call with a zero timeout) returns non-zero, or
 *  the timeout expires (timeout_ns < 0: never; 0 is handled by the
 *  callers).  nofds: there is nothing to wait for (a sleep).  The call
 *  site (TRUST_SITE in the caller) identifies the call for
 *  repeated-timeout detection.  m: the caller's mark (fd_mark), if it
 *  took one. */
template<typename Probe>
static int wait_ready(Probe probe, int64_t timeout_ns, bool nofds,
		const TrustMark *m = NULL)
{
	uint64_t start = mono_ns();
	if (trust && nofds && timeout_ns > 0) {
		trust_sleep_point("poll with no descriptors (repeated)");
		struct timespec slice = { 0, POLL_SLICE_NS };
		model_nanosleep(&slice, NULL);
		trust->timePasses(thread_current_id(), start + timeout_ns);
		return 0;
	}
	TrustMark mark = m ? *m : trust ? trust_timeout_mark() : TrustMark();
	while (true) {
		if (trust && trust->spinOverBound(thread_current_id())) {
			/* waits on the kernel, not on model memory: not checkable */
			cds_block_region(BLOCK_NONE);
			cds_assume(0, "poll (waits forever)");
		}
		struct timespec slice = { 0, POLL_SLICE_NS };
		model_nanosleep(&slice, NULL);	/* the model's THREAD_SLEEP (sleeps.cc) */
		int r = probe();
		if (r != 0)
			return r;
		if (trust) {
			if (timeout_ns > 0 && !trust_timeout_blocks(NULL, mark)) {
				trust->noteTimeout(thread_current_id(), NULL, mark);
				trust->timePasses(thread_current_id(), start + timeout_ns);
				return 0;
			}
		} else if (timeout_ns > 0 && mono_ns() - start >= (uint64_t)timeout_ns)
			return 0;
	}
}

/** The kernel's answer r for fds, with the readability of modelled read
 *  ends replaced by the model's.  *only: every descriptor is one.  -g, a
 *  set that mixes modelled and other descriptors: the kernel's answer for
 *  all (a load of every channel word in every probe of a waiting loop
 *  multiplied the executions; the reads still synchronize). */
static int poll_adjust(struct pollfd *fds, nfds_t n, int r, bool *only)
{
	if (only)
		*only = false;
	if (r < 0)
		return r;
	bool all = true;
	for (nfds_t i = 0;i < n;i++)
		if (fds[i].fd >= 0 && !fdm_modelled(fds[i].fd))
			all = false;
	if (trust && !all)
		return r;
	cds_block_region(BLOCK_PRIM);
	for (nfds_t i = 0;i < n;i++) {
		if (fds[i].fd < 0)
			continue;
		int m = fdm_readable(fds[i].fd, fds[i].revents & (POLLIN | POLLRDNORM | POLLHUP));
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

/** Fuzzing, nothing ready, every descriptor modelled and no timeout: wait
 *  until a channel changes (fdm_wait), so a wait nothing can end blocks
 *  the thread and is reported as a deadlock. */
template<typename Probe>
static int fuzz_fd_wait(Probe probe, bool &only, bool nofds)
{
	while (true) {
		uint32_t g = fdm_gen();
		int r = probe();
		if (r != 0)
			return r;
		if (!only)	/* a channel left the model */
			return wait_ready(probe, -1, nofds);
		fdm_wait(g);
	}
}

/** -g, nothing ready and every descriptor modelled: the loads of the
 *  channel words decide.  Block (no timeout), or time out unless the
 *  timeout repeats (trust_timeout blocks then). */
static int trust_fd_wait(int64_t timeout_ns, uint64_t start, const TrustMark &mark,
		const char *pos)
{
	if (timeout_ns < 0)
		cds_assume(0, pos);
	trust_timeout(NULL, mark, pos);
	trust->timePasses(thread_current_id(), start + timeout_ns);
	return 0;
}

/** -g: the mark of a call that may wait for modelled descriptors, taken
 *  before the probe's loads (they decide the block) and with the call
 *  site.  Not for a call with no descriptors (a sleep: wait_ready). */
static TrustMark fd_mark(bool wait, bool nofds)
{
	if (trust && wait && !nofds)
		return trust_timeout_mark();
	return TrustMark();
}

/** Does the call wait for nothing (no descriptor, or only negative ones,
 *  which poll ignores)? */
static bool no_fds(const struct pollfd *fds, nfds_t n)
{
	for (nfds_t i = 0;i < n;i++)
		if (fds[i].fd >= 0)
			return false;
	return true;
}

static int poll_at(struct pollfd *fds, nfds_t n, int timeout, void *site)
{
	static int (*real)(struct pollfd *, nfds_t, int);
	if (!real)
		real = (int (*)(struct pollfd *, nfds_t, int))real_fn("poll");
	if (!modelled())
		return real(fds, n, timeout);
	trust_site = (uintptr_t)site;
	bool only = false, nofds = no_fds(fds, n);
	auto probe = [&]() { return poll_adjust(fds, n, real(fds, n, 0), &only); };
	int64_t t = timeout < 0 ? -1 : (int64_t)timeout * 1000000;
	uint64_t start = mono_ns();
	TrustMark mark = fd_mark(t != 0, nofds);
	int r = probe();
	if (r != 0 || t == 0)
		return r;
	if (trust && only && !nofds)
		return trust_fd_wait(t, start, mark, "poll (waits)");
	if (!trust && only && !nofds && t < 0)
		return fuzz_fd_wait(probe, only, nofds);
	return wait_ready(probe, t, nofds, trust && !nofds ? &mark : NULL);
}

static int ppoll_at(struct pollfd *fds, nfds_t n, const struct timespec *tmo,
		const sigset_t *sigmask, void *site)
{
	static int (*real)(struct pollfd *, nfds_t, const struct timespec *, const sigset_t *);
	if (!real)
		real = (int (*)(struct pollfd *, nfds_t, const struct timespec *, const sigset_t *))real_fn("ppoll");
	if (!modelled())
		return real(fds, n, tmo, sigmask);
	trust_site = (uintptr_t)site;
	struct timespec zero = { 0, 0 };
	bool only = false;
	auto probe = [&]() { return poll_adjust(fds, n, real(fds, n, &zero, sigmask), &only); };
	int64_t t = ts_to_ns(tmo);
	bool nofds = no_fds(fds, n);
	uint64_t start = mono_ns();
	TrustMark mark = fd_mark(t != 0, nofds);
	int r = probe();
	if (r != 0 || t == 0)
		return r;
	if (trust && only && !nofds)
		return trust_fd_wait(t, start, mark, "ppoll (waits)");
	if (!trust && only && !nofds && t < 0)
		return fuzz_fd_wait(probe, only, nofds);
	return wait_ready(probe, t, nofds, trust && !nofds ? &mark : NULL);
}

extern "C" int poll(struct pollfd *fds, nfds_t n, int timeout)
{
	return poll_at(fds, n, timeout, __builtin_return_address(0));
}

extern "C" int ppoll(struct pollfd *fds, nfds_t n, const struct timespec *tmo,
		const sigset_t *sigmask)
{
	return ppoll_at(fds, n, tmo, sigmask, __builtin_return_address(0));
}

/* fortified programs (_FORTIFY_SOURCE) call these */
extern "C" int __poll_chk(struct pollfd *fds, nfds_t n, int timeout, size_t fdslen)
{
	return poll_at(fds, n, timeout, __builtin_return_address(0));
}

extern "C" int __ppoll_chk(struct pollfd *fds, nfds_t n, const struct timespec *tmo,
		const sigset_t *sigmask, size_t fdslen)
{
	return ppoll_at(fds, n, tmo, sigmask, __builtin_return_address(0));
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
		*only = false;
		if (k < 0)
			return k;
		bool all = true;
		for (int fd = 0;fd < nfds && fd < FD_SETSIZE;fd++) {
			if ((pw && FD_ISSET(fd, &w)) || (pe && FD_ISSET(fd, &e)))
				all = false;
			if (pr && FD_ISSET(fd, &r) && !fdm_modelled(fd))
				all = false;
		}
		if (trust && !all)	/* mixed: the kernel's answer (poll_adjust) */
			return k;
		cds_block_region(BLOCK_PRIM);
		for (int fd = 0;fd < nfds && fd < FD_SETSIZE;fd++) {
			bool inr = pr && FD_ISSET(fd, &r);
			if (!inr)
				continue;
			int m = fdm_readable(fd, FD_ISSET(fd, pr));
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
	TRUST_SITE();
	fdsets saved(rd, wr, ex);
	bool only = false;
	auto probe = [&]() {
		struct timeval zero = { 0, 0 };
		saved.restore();
		return saved.adjust(nfds, real(nfds, rd, wr, ex, &zero), &only);
	};
	int64_t t = tv ? (int64_t)tv->tv_sec * 1000000000 + (int64_t)tv->tv_usec * 1000 : -1;
	uint64_t start = mono_ns();
	TrustMark mark = fd_mark(t != 0, nfds == 0);
	int r = probe();
	if (r != 0 || t == 0)
		return r;
	if (trust && only && nfds != 0)
		r = trust_fd_wait(t, start, mark, "select (waits)");
	else if (!trust && only && nfds != 0 && t < 0)
		r = fuzz_fd_wait(probe, only, false);
	else
		r = wait_ready(probe, t, nfds == 0, trust && nfds != 0 ? &mark : NULL);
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
	TRUST_SITE();
	fdsets saved(rd, wr, ex);
	struct timespec zero = { 0, 0 };
	bool only = false;
	auto probe = [&]() {
		saved.restore();
		return saved.adjust(nfds, real(nfds, rd, wr, ex, &zero, sigmask), &only);
	};
	int64_t t = ts_to_ns(tmo);
	uint64_t start = mono_ns();
	TrustMark mark = fd_mark(t != 0, nfds == 0);
	int r = probe();
	if (r != 0 || t == 0)
		return r;
	if (trust && only && nfds != 0)
		return trust_fd_wait(t, start, mark, "pselect (waits)");
	if (!trust && only && nfds != 0 && t < 0)
		return fuzz_fd_wait(probe, only, false);
	return wait_ready(probe, t, nfds == 0, trust && nfds != 0 ? &mark : NULL);
}

/* epoll on pipes and eventfds: the program's interest lists are kept
 * (epoll_ctl), and an epoll_wait whose list holds only modelled read ends,
 * level-triggered and for input, is answered as a poll of them, so the
 * model decides it (-g replays agree; the kernel's answer made them
 * diverge).  Any other list asks the kernel. */
#define EPM_MAX 1024	/* epoll descriptors kept */
#define EPM_FDS 32	/* entries per list */
struct epm_list {
	bool known;		/* made by epoll_create while modelled */
	int n;			/* entries; -1: not kept (the kernel decides) */
	int fd[EPM_FDS];
	struct epoll_event ev[EPM_FDS];
};
static struct epm_list epm[EPM_MAX];	/* per execution (snapshot) */

static struct epm_list *epm_of(int epfd)
{
	return (epfd >= 0 && epfd < EPM_MAX && epm[epfd].known) ? &epm[epfd] : NULL;
}

extern "C" int epoll_create1(int flags)
{
	static int (*real)(int);
	if (!real)
		real = (int (*)(int))real_fn("epoll_create1");
	int fd = real(flags);
	if (modelled() && fd >= 0 && fd < EPM_MAX) {
		epm[fd].known = true;
		epm[fd].n = 0;
	}
	return fd;
}

extern "C" int epoll_create(int size)
{
	static int (*real)(int);
	if (!real)
		real = (int (*)(int))real_fn("epoll_create");
	int fd = real(size);
	if (modelled() && fd >= 0 && fd < EPM_MAX) {
		epm[fd].known = true;
		epm[fd].n = 0;
	}
	return fd;
}

extern "C" int epoll_ctl(int epfd, int op, int fd, struct epoll_event *ev)
{
	static int (*real)(int, int, int, struct epoll_event *);
	if (!real)
		real = (int (*)(int, int, int, struct epoll_event *))real_fn("epoll_ctl");
	int r = real(epfd, op, fd, ev);
	struct epm_list *l = epm_of(epfd);
	if (r != 0 || l == NULL || l->n < 0)
		return r;
	int i = 0;
	while (i < l->n && l->fd[i] != fd)
		i++;
	if (op == EPOLL_CTL_DEL) {
		if (i < l->n) {
			l->n--;
			l->fd[i] = l->fd[l->n];
			l->ev[i] = l->ev[l->n];
		}
	} else if (i < l->n)
		l->ev[i] = *ev;
	else if (l->n == EPM_FDS)
		l->n = -1;
	else {
		l->fd[l->n] = fd;
		l->ev[l->n] = *ev;
		l->n++;
	}
	return r;
}

/** fd was closed: the kernel drops it from every interest list (as it
 *  does once its last descriptor closes; dups are not followed here). */
void epm_closed(int fd)
{
	for (int e = 0;e < EPM_MAX;e++) {
		struct epm_list *l = &epm[e];
		if (e == fd)
			l->known = false;
		if (!l->known)
			continue;
		for (int i = 0;i < l->n;i++)
			if (l->fd[i] == fd) {
				l->n--;
				l->fd[i] = l->fd[l->n];
				l->ev[i] = l->ev[l->n];
				break;
			}
	}
}

/** epoll_wait by the model (see above): -2 if the kernel must answer. */
static int epm_wait(int epfd, struct epoll_event *events, int maxevents,
		int64_t timeout_ns, void *site)
{
	struct epm_list *l = epm_of(epfd);
	if (l == NULL || l->n <= 0 || maxevents <= 0)
		return -2;
	const uint32_t ok = EPOLLIN | EPOLLRDNORM | EPOLLRDHUP | EPOLLHUP | EPOLLERR;
	struct pollfd pf[EPM_FDS];
	for (int i = 0;i < l->n;i++) {
		if ((l->ev[i].events & ~ok) || !(l->ev[i].events & EPOLLIN) ||
				!fdm_modelled(l->fd[i]))
			return -2;
		pf[i].fd = l->fd[i];
		pf[i].events = POLLIN;
		pf[i].revents = 0;
	}
	int ms = timeout_ns < 0 ? -1 : (int)((timeout_ns + 999999) / 1000000);
	int n = l->n;
	int r = poll_at(pf, n, ms, site);
	if (r <= 0)
		return r;
	int k = 0;
	for (int i = 0;i < n && k < maxevents;i++) {
		if (!pf[i].revents)
			continue;
		uint32_t e = 0;
		if (pf[i].revents & POLLIN)
			e |= EPOLLIN;
		if (pf[i].revents & POLLHUP)
			e |= EPOLLHUP;
		if (pf[i].revents & POLLERR)
			e |= EPOLLERR;
		events[k].events = e & (l->ev[i].events | EPOLLHUP | EPOLLERR);
		events[k].data = l->ev[i].data;
		k++;
	}
	return k;
}

extern "C" int epoll_wait(int epfd, struct epoll_event *events, int maxevents, int timeout)
{
	static int (*real)(int, struct epoll_event *, int, int);
	if (!real)
		real = (int (*)(int, struct epoll_event *, int, int))real_fn("epoll_wait");
	if (!modelled())
		return real(epfd, events, maxevents, timeout);
	int m = epm_wait(epfd, events, maxevents, timeout < 0 ? -1 : (int64_t)timeout * 1000000,
			__builtin_return_address(0));
	if (m != -2)
		return m;
	TRUST_SITE();
	auto probe = [&]() { return real(epfd, events, maxevents, 0); };
	int r = probe();
	if (r != 0 || timeout == 0)
		return r;
	return wait_ready(probe, timeout < 0 ? -1 : (int64_t)timeout * 1000000, false);
}

extern "C" int epoll_pwait(int epfd, struct epoll_event *events, int maxevents, int timeout,
		const sigset_t *sigmask)
{
	static int (*real)(int, struct epoll_event *, int, int, const sigset_t *);
	if (!real)
		real = (int (*)(int, struct epoll_event *, int, int, const sigset_t *))real_fn("epoll_pwait");
	if (!modelled())
		return real(epfd, events, maxevents, timeout, sigmask);
	if (sigmask == NULL) {
		int m = epm_wait(epfd, events, maxevents, timeout < 0 ? -1 : (int64_t)timeout * 1000000,
				__builtin_return_address(0));
		if (m != -2)
			return m;
	}
	TRUST_SITE();
	auto probe = [&]() { return real(epfd, events, maxevents, 0, sigmask); };
	int r = probe();
	if (r != 0 || timeout == 0)
		return r;
	return wait_ready(probe, timeout < 0 ? -1 : (int64_t)timeout * 1000000, false);
}

extern "C" int epoll_pwait2(int epfd, struct epoll_event *events, int maxevents,
		const struct timespec *tmo, const sigset_t *sigmask)
{
	static int (*real)(int, struct epoll_event *, int, const struct timespec *, const sigset_t *);
	if (!real)
		real = (int (*)(int, struct epoll_event *, int, const struct timespec *, const sigset_t *))real_fn("epoll_pwait2");
	if (!modelled())
		return real(epfd, events, maxevents, tmo, sigmask);
	if (sigmask == NULL) {
		int m = epm_wait(epfd, events, maxevents, ts_to_ns(tmo), __builtin_return_address(0));
		if (m != -2)
			return m;
	}
	TRUST_SITE();
	struct timespec zero = { 0, 0 };
	auto probe = [&]() { return real(epfd, events, maxevents, &zero, sigmask); };
	int r = probe();
	int64_t t = ts_to_ns(tmo);
	if (r != 0 || t == 0)
		return r;
	return wait_ready(probe, t, false);
}
