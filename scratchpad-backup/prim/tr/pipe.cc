/* Pipes and eventfds as synchronizing objects.
 *
 * A thread that writes a pipe or an eventfd and a thread that reads or
 * polls it synchronize in the kernel, which the model does not see: GLib's
 * and Qt's event-loop wakeups (set a flag, write an eventfd; the woken
 * thread polls, reads the eventfd, checks the flag) found the flag stale
 * and polled forever.  And in -g mode a poll answered by the kernel
 * depends on the physical schedule, which replays do not reproduce.
 *
 * So every pipe and eventfd created by a model thread gets a model word,
 * the "channel" word, at a fixed address (a static table, the same in every
 * execution):
 *  - bits 0..62: the bytes in the pipe / the eventfd counter, as the kernel
 *    has them; bit 63: every write end of the pipe is closed (EOF);
 *  - write() is an acq_rel read-modify-write of the word that adds what the
 *    kernel took; read() is an acq_rel read-modify-write that takes what it
 *    returns (a read that finds nothing writes the word back unchanged);
 *    the real system call runs between the RMW's read and write parts, so
 *    the kernel's operations happen in the word's modification order, which
 *    is total (every write of the word but the creation store is an RMW);
 *  - the last close of a pipe's write ends sets bit 63 (acq_rel RMW);
 *  - poll/ppoll/select/pselect answer readability of a channel's read end
 *    with an acquire load of the word (epoll.cc), not with the kernel's
 *    state, so the answer is an event of the execution (-g replays agree
 *    with it) and a ready answer synchronizes with the write that made it;
 *  - a blocking read that finds nothing waits: -g blocks the thread on the
 *    load (a later write revisits it; a deadlock if it reads the last
 *    write), fuzzing sleeps and reads again.
 * dup/dup2/dup3 share the channel.  Not covered: descriptors duplicated
 * with fcntl(F_DUPFD), passed between processes, or used through readv/
 * writev/send/recv, splice, epoll readiness (epoll asks the kernel; read()
 * still synchronizes), and blocking writes to a full pipe (the kernel
 * would block the whole process).  Pipes created before the model starts
 * are not modelled. */
#include "common.h"
#include <unistd.h>
#include "model.h"
#include "threads-model.h"
#include "snapshot-interface.h"
#include "cmodelint.h"
#include "trust.h"
#include "fdmodel.h"
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <sys/eventfd.h>

#define FDM_MAX 1024
#define CH_CLOSED (1ull << 63)
#define CH_COUNT (CH_CLOSED - 1)
#define O_ACQ 2
#define O_ACQREL 4

enum { CH_FREE, CH_PIPE, CH_EFD, CH_EFD_SEM };

struct channel {
	uint64_t word;		/* the model word (see above) */
	int kind;
	int writers;		/* open write ends (pipes) */
	int fds;		/* open descriptors */
};

/* Per execution: every execution starts from the snapshot, before any
 * model thread made a pipe. */
static struct channel chans[FDM_MAX];
static int16_t fd_chan[FDM_MAX];	/* channel index + 1, 0: not modelled */
static bool fd_writer[FDM_MAX];		/* the write end of a pipe */

static void *real_fn(const char *name)
{
	void *f = dlsym(RTLD_NEXT, name);
	if (f == NULL) {
		fputs(dlerror(), stderr);
		exit(EXIT_FAILURE);
	}
	return f;
}

static bool modelled()
{
	return model && !GET_MODEL_FLAG && thread_current() != NULL;
}

static struct channel *chan_of(int fd)
{
	if (fd < 0 || fd >= FDM_MAX || fd_chan[fd] == 0 || !modelled())
		return NULL;
	return &chans[fd_chan[fd] - 1];
}

/** A new channel for descriptor 'fd' (the slot of the descriptor if free,
 *  so slots follow the kernel's lowest-free-descriptor rule), with its
 *  creation store. */
static int chan_new(int fd, int kind, uint64_t init)
{
	int c = -1;
	if (fd >= 0 && fd < FDM_MAX && chans[fd].kind == CH_FREE)
		c = fd;
	for (int i = 0;c < 0 && i < FDM_MAX;i++)
		if (chans[i].kind == CH_FREE)
			c = i;
	if (c < 0)
		return -1;
	chans[c].kind = kind;
	chans[c].writers = 0;
	chans[c].fds = 0;
	cds_atomic_store64(&chans[c].word, init & CH_COUNT, 0, "pipe/eventfd creation");
	return c;
}

static void fd_attach(int fd, int c, bool writer)
{
	if (fd < 0 || fd >= FDM_MAX)
		return;
	fd_chan[fd] = c + 1;
	fd_writer[fd] = writer;
	chans[c].fds++;
	if (writer)
		chans[c].writers++;
}

/** The descriptor is closed (or replaced by dup2). */
static void fd_detach(int fd)
{
	struct channel *c = chan_of(fd);
	if (c == NULL)
		return;
	fd_chan[fd] = 0;
	if (fd_writer[fd] && --c->writers == 0) {
		/* the last write end: readers see EOF */
		uint64_t v = model_rmwr_action_helper(&c->word, O_ACQREL, "close");
		model_rmw_action_helper(&c->word, v | CH_CLOSED, O_ACQREL, "close");
		c->word = v | CH_CLOSED;
	}
	fd_writer[fd] = false;
	if (--c->fds == 0)
		c->kind = CH_FREE;
}

/* ------------------------------------------------------------------ */
/* creation                                                             */
/* ------------------------------------------------------------------ */

static void register_pipe(int fildes[2])
{
	if (!modelled())
		return;
	int c = chan_new(fildes[0], CH_PIPE, 0);
	if (c < 0)
		return;
	fd_attach(fildes[0], c, false);
	fd_attach(fildes[1], c, true);
}

int pipe(int fildes[2]) {
	createModelIfNotExist();
	static int (*real)(int[2]);
	if (!real)
		real = (int (*)(int[2]))real_fn("pipe");
	int r = real(fildes);
	if (r == 0)
		register_pipe(fildes);
	return r;
}

extern "C" int pipe2(int fildes[2], int flags) {
	createModelIfNotExist();
	static int (*real)(int[2], int);
	if (!real)
		real = (int (*)(int[2], int))real_fn("pipe2");
	int r = real(fildes, flags);
	if (r == 0)
		register_pipe(fildes);
	return r;
}

extern "C" int eventfd(unsigned int initval, int flags) {
	createModelIfNotExist();
	static int (*real)(unsigned int, int);
	if (!real)
		real = (int (*)(unsigned int, int))real_fn("eventfd");
	int fd = real(initval, flags);
	if (fd >= 0 && modelled()) {
		int c = chan_new(fd, (flags & EFD_SEMAPHORE) ? CH_EFD_SEM : CH_EFD, initval);
		if (c >= 0)
			fd_attach(fd, c, false);
	}
	return fd;
}

extern "C" int close(int fd) {
	static int (*real)(int);
	if (!real)
		real = (int (*)(int))real_fn("close");
	if (chan_of(fd) != NULL)
		fd_detach(fd);
	return real(fd);
}

static void dup_attach(int old, int nfd)
{
	struct channel *c = chan_of(old);
	if (c != NULL && nfd >= 0 && nfd != old) {
		bool w = fd_writer[old];
		fd_attach(nfd, (int)(c - chans), w);
	}
}

extern "C" int dup(int old) {
	static int (*real)(int);
	if (!real)
		real = (int (*)(int))real_fn("dup");
	int r = real(old);
	dup_attach(old, r);
	return r;
}

extern "C" int dup2(int old, int nfd) {
	static int (*real)(int, int);
	if (!real)
		real = (int (*)(int, int))real_fn("dup2");
	if (old != nfd && chan_of(nfd) != NULL && fcntl(old, F_GETFD) != -1)
		fd_detach(nfd);
	int r = real(old, nfd);
	dup_attach(old, r);
	return r;
}

extern "C" int dup3(int old, int nfd, int flags) {
	static int (*real)(int, int, int);
	if (!real)
		real = (int (*)(int, int, int))real_fn("dup3");
	if (old != nfd && chan_of(nfd) != NULL && fcntl(old, F_GETFD) != -1)
		fd_detach(nfd);
	int r = real(old, nfd, flags);
	dup_attach(old, r);
	return r;
}

/* ------------------------------------------------------------------ */
/* read and write                                                       */
/* ------------------------------------------------------------------ */

typedef ssize_t (*rw_fn)(int, void *, size_t);

static ssize_t real_read(int fd, void *buf, size_t n)
{
	static rw_fn real;
	if (!real)
		real = (rw_fn)real_fn("read");
	return real(fd, buf, n);
}

static ssize_t real_write(int fd, const void *buf, size_t n)
{
	static ssize_t (*real)(int, const void *, size_t);
	if (!real)
		real = (ssize_t (*)(int, const void *, size_t))real_fn("write");
	return real(fd, buf, n);
}

static ssize_t chan_write(struct channel *c, int fd, const void *buf, size_t n)
{
	uint64_t v = model_rmwr_action_helper(&c->word, O_ACQREL, "write");
	ssize_t r = real_write(fd, buf, n);
	int e = errno;
	uint64_t nv = v;
	if (r > 0) {
		uint64_t add = c->kind == CH_PIPE ? (uint64_t)r : (n >= 8 ? *(const uint64_t *)buf : 0);
		uint64_t cnt = v & CH_COUNT;
		cnt = (add > CH_COUNT - cnt) ? CH_COUNT : cnt + add;
		nv = (v & CH_CLOSED) | cnt;
	}
	model_rmw_action_helper(&c->word, nv, O_ACQREL, "write");
	c->word = nv;
	errno = e;
	return r;
}

int model_nanosleep(const struct timespec *rqtp, struct timespec *rmtp);

/** Wait (blocking descriptor) until the channel has data or EOF. */
static void chan_wait_readable(struct channel *c)
{
	while (true) {
		cds_block_region(BLOCK_PRIM);
		uint64_t v = cds_atomic_load64(&c->word, O_ACQ, "read (wait)");
		if (v != 0)
			return;
		if (trust)
			cds_assume(0, "read (blocked)");
		struct timespec slice = { 0, 1000000 };
		model_nanosleep(&slice, NULL);	/* the model's THREAD_SLEEP */
	}
}

static ssize_t chan_read(struct channel *c, int fd, void *buf, size_t n)
{
	bool nonblock = (fcntl(fd, F_GETFL) & O_NONBLOCK) != 0;
	while (true) {
		if (!nonblock)
			chan_wait_readable(c);
		uint64_t v = model_rmwr_action_helper(&c->word, O_ACQREL, "read");
		uint64_t cnt = v & CH_COUNT, nv = v;
		ssize_t r;
		int e = 0;
		if (cnt == 0) {
			if (c->kind == CH_PIPE && (v & CH_CLOSED))
				r = 0;			/* EOF */
			else if (nonblock) {
				r = -1;
				e = EAGAIN;
			} else {
				/* lost the data to another reader: wait again */
				model_rmw_action_helper(&c->word, v, O_ACQREL, "read");
				continue;
			}
		} else if (c->kind != CH_PIPE && n < 8) {
			r = -1;
			e = EINVAL;
		} else {
			r = real_read(fd, buf, n);
			e = errno;
			if (r > 0) {
				if (c->kind == CH_PIPE)
					nv = v - (uint64_t)r;
				else if (c->kind == CH_EFD_SEM)
					nv = v - 1;
				else
					nv = v & CH_CLOSED;
			}
		}
		model_rmw_action_helper(&c->word, nv, O_ACQREL, "read");
		c->word = nv;
		errno = e;
		return r;
	}
}

extern "C" ssize_t write(int fd, const void *buf, size_t n) {
	struct channel *c = chan_of(fd);
	if (c != NULL && fd_writer[fd] == (c->kind == CH_PIPE))
		return chan_write(c, fd, buf, n);
	return real_write(fd, buf, n);
}

extern "C" ssize_t read(int fd, void *buf, size_t n) {
	struct channel *c = chan_of(fd);
	if (c != NULL && !fd_writer[fd])
		return chan_read(c, fd, buf, n);
	return real_read(fd, buf, n);
}

/* fortified programs (_FORTIFY_SOURCE) */
extern "C" ssize_t __read_chk(int fd, void *buf, size_t n, size_t buflen) {
	return read(fd, buf, n);
}

/* glibc's own calls read/write internally, bypassing the wrappers */
extern "C" int eventfd_read(int fd, eventfd_t *value) {
	return read(fd, value, sizeof(*value)) == sizeof(*value) ? 0 : -1;
}

extern "C" int eventfd_write(int fd, eventfd_t value) {
	return write(fd, &value, sizeof(value)) == sizeof(value) ? 0 : -1;
}

/* ------------------------------------------------------------------ */
/* readiness, for poll and select (epoll.cc)                            */
/* ------------------------------------------------------------------ */

int fdm_readable(int fd)
{
	struct channel *c = chan_of(fd);
	if (c == NULL || fd_writer[fd])
		return -1;
	uint64_t v = cds_atomic_load64(&c->word, O_ACQ, "poll");
	int r = 0;
	if (v & CH_COUNT)
		r |= FDM_IN;
	if (v & CH_CLOSED)
		r |= FDM_HUP;
	return r;
}
