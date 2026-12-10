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
 *  - bits 0..61: the bytes in the pipe / the eventfd counter, as the kernel
 *    has them; bit 62: the channel left the model; bit 63: every write end
 *    of the pipe is closed (EOF);
 *  - write() is an acq_rel read-modify-write of the word that adds what the
 *    kernel took; read() is an acq_rel read-modify-write that takes what it
 *    returns (a read that finds nothing writes the word back unchanged);
 *    the real system call runs between the RMW's read and write parts, so
 *    the kernel's operations happen in the word's modification order, which
 *    is total (every write of the word but the creation store is an RMW);
 *  - the last close of a pipe's write ends sets bit 63 (acq_rel RMW);
 *  - poll/ppoll/select/pselect answer readability of a channel's read end
 *    with an acquire load of the word (epoll.cc; fuzzing: an RMW that
 *    leaves it unchanged, which reads the latest value), not with the kernel's
 *    state, so the answer is an event of the execution (-g replays agree
 *    with it) and a ready answer synchronizes with the write that made it;
 *  - a blocking read that finds nothing waits: -g blocks the thread on the
 *    load (a later write revisits it; a deadlock if it reads the last
 *    write); fuzzing waits on chan_gen as on a futex (every write, close
 *    and escape wakes it), so a wait nothing can end is a deadlock;
 *  - before the real read, the kernel is asked (zero-timeout poll): if the
 *    model has data the kernel does not, another reader took it first: -g
 *    cuts the execution (the word's order is not the order the reads ran
 *    in), fuzzing takes the channel out of the model; the real read would
 *    block the whole process.  Fuzzing also takes it out when the model
 *    says empty and the kernel has data (a writer the model does not see);
 *  - writev is modelled like write.
 * dup/dup2/dup3 and fcntl(F_DUPFD) share the channel (a copy at or above
 * FDM_MAX takes it out of the model); close_range and closefrom close it.
 * fdopen, dprintf, readv, splice, tee, vmsplice, sendfile and
 * copy_file_range take the channel out of the model (stdio reads, writes
 * and closes it where the model cannot see; fdopen also forgets the fd).
 * Taking a channel out sets bit 62 of the word (an RMW), so a -g reader
 * blocked on the word is revisited and reads from the kernel.
 * dup/dup2/dup3 share the channel.
 *
 * A channel leaves the model once another process may reach one of its
 * descriptors (the word only sees this process's reads and writes, so a
 * read end whose writer is a child would read EOF): fork, vfork, clone
 * (not of a thread) and system/popen hand over every descriptor (even
 * close-on-exec ones: a forked child runs code before it execs, e.g.
 * GLib's exec-error report pipe); posix_spawn/posix_spawnp hand over the
 * descriptors without close-on-exec and the sources of the file actions'
 * dup2s (posix_spawn_file_actions_adddup2).  The kernel then does its
 * reads and writes and answers poll and select.  A blocking read waits the
 * model's way (asking the kernel with a 1 ms timeout, sleeping as a model
 * thread in between), so the other threads run while it waits.  Reads and
 * writes stay acq_rel RMWs of the word, leaving it unchanged, so a wakeup
 * this process writes still synchronizes with the read that consumes it
 * (GLib's wakeup eventfd after a fork).  An exec needs nothing: the new
 * image starts without channels.
 *
 * Not covered: descriptors passed between processes by SCM_RIGHTS or
 * used through send/recv, epoll lists that are not only modelled read
 * ends (the kernel answers; read() still synchronizes), and blocking
 * writes to a full pipe (the kernel would block the whole process).
 * Pipes created before the model starts are not modelled. */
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
#include <poll.h>
#include <sched.h>
#include <signal.h>
#include <spawn.h>
#include <stdarg.h>
#include <sys/syscall.h>
#include <sys/uio.h>
#include <linux/futex.h>
#include <linux/close_range.h>
#include <limits.h>
#include "execution.h"

#define FDM_MAX 1024
#define CH_CLOSED (1ull << 63)
#define CH_ESC (1ull << 62)	/* the channel left the model (chan_escape) */
#define CH_COUNT (CH_ESC - 1)
#define O_ACQ 2
#define O_ACQREL 4

enum { CH_FREE, CH_PIPE, CH_EFD, CH_EFD_SEM };

struct channel {
	uint64_t word;		/* the model word (see above) */
	int kind;
	int writers;		/* open write ends (pipes) */
	int fds;		/* open descriptors */
	bool escaped;		/* another process may use it: the kernel
				   decides (see above) */
};

/* Per execution: every execution starts from the snapshot, before any
 * model thread made a pipe. */
static struct channel chans[FDM_MAX];
static int16_t fd_chan[FDM_MAX];	/* channel index + 1, 0: not modelled */
static bool fd_writer[FDM_MAX];		/* the write end of a pipe */
/* Fuzzing: bumped (and futex-woken) by every write, close and escape of a
 * channel; a thread that must wait for a channel waits on it as on a
 * futex, so a wait nothing can end blocks the thread and is reported as a
 * deadlock (it slept in 1 ms slices forever, and memory grew). */
static uint32_t chan_gen;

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
	chans[c].escaped = false;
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

static void chan_changed();
static void chan_escape(int c);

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
		chan_changed();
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
	if (modelled())
		epm_closed(fd);
	return real(fd);
}

static void dup_attach(int old, int nfd)
{
	struct channel *c = chan_of(old);
	if (c != NULL && nfd >= FDM_MAX) {
		/* beyond the table: its writes and closes would go unseen */
		chan_escape((int)(c - chans));
		return;
	}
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
	if (r >= 0 && old != nfd && modelled())
		epm_closed(nfd);	/* an epoll descriptor it replaced */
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
	if (r >= 0 && old != nfd && modelled())
		epm_closed(nfd);	/* an epoll descriptor it replaced */
	return r;
}

/* ------------------------------------------------------------------ */
/* other processes                                                      */
/* ------------------------------------------------------------------ */

/** Fuzzing: a channel changed; wake the threads waiting for one. */
static void chan_changed()
{
	if (trust)
		return;
	chan_gen++;
	syscall(SYS_futex, &chan_gen, FUTEX_WAKE_PRIVATE, INT_MAX, NULL, NULL, 0);
}

/** Channel c leaves the model: the kernel decides from now on.  The
 *  word gets CH_ESC (an RMW), so a -g reader blocked on it is revisited
 *  and reads again (from the kernel). */
static void chan_escape(int c)
{
	if (chans[c].escaped)
		return;
	chans[c].escaped = true;
	uint64_t *w = &chans[c].word;
	uint64_t v = model_rmwr_action_helper(w, O_ACQREL, "pipe/eventfd leaves the model");
	model_rmw_action_helper(w, v | CH_ESC, O_ACQREL, "pipe/eventfd leaves the model");
	*w = v | CH_ESC;
	chan_changed();
}

static void chan_escape_fd(int fd)
{
	if (modelled() && fd >= 0 && fd < FDM_MAX && fd_chan[fd] != 0)
		chan_escape(fd_chan[fd] - 1);
}

/** The model stops tracking descriptor fd (closed or taken over where it
 *  cannot see): its channel leaves the model, and the number is free. */
static void fd_forget(int fd)
{
	if (fd < 0 || fd >= FDM_MAX || fd_chan[fd] == 0)
		return;
	struct channel *c = &chans[fd_chan[fd] - 1];
	chan_escape(fd_chan[fd] - 1);
	fd_chan[fd] = 0;
	if (fd_writer[fd])
		c->writers--;
	fd_writer[fd] = false;
	if (--c->fds == 0)
		c->kind = CH_FREE;
}

/** Another process gets this process's descriptors: every one ('all'),
 *  or those without close-on-exec. */
static void escape_fds(bool all)
{
	if (!modelled())
		return;
	for (int fd = 0;fd < FDM_MAX;fd++)
		if (fd_chan[fd] != 0 && (all || (fcntl(fd, F_GETFD) & FD_CLOEXEC) == 0))
			chan_escape(fd_chan[fd] - 1);
}

extern "C" pid_t fork(void) {
	static pid_t (*real)(void);
	if (!real)
		real = (pid_t (*)(void))real_fn("fork");
	escape_fds(true);
	return real();
}

/* POSIX allows vfork to be fork; a wrapper cannot return into a vfork
 * child (it shares the parent's stack). */
extern "C" pid_t vfork(void) {
	return fork();
}

extern "C" int clone(int (*fn)(void *), void *stack, int flags, void *arg, ...) {
	static int (*real)(int (*)(void *), void *, int, void *, ...);
	if (!real)
		real = (int (*)(int (*)(void *), void *, int, void *, ...))real_fn("clone");
	va_list ap;
	va_start(ap, arg);
	pid_t *ptid = va_arg(ap, pid_t *);
	void *tls = va_arg(ap, void *);
	pid_t *ctid = va_arg(ap, pid_t *);
	va_end(ap);
	if (!(flags & CLONE_THREAD))
		escape_fds(true);
	return real(fn, stack, flags, arg, ptid, tls, ctid);
}

typedef int (*spawn_fn)(pid_t *, const char *, const posix_spawn_file_actions_t *,
		const posix_spawnattr_t *, char *const[], char *const[]);

extern "C" int posix_spawn(pid_t *pid, const char *path, const posix_spawn_file_actions_t *fa,
		const posix_spawnattr_t *attr, char *const argv[], char *const envp[]) {
	static spawn_fn real;
	if (!real)
		real = (spawn_fn)real_fn("posix_spawn");
	escape_fds(false);
	return real(pid, path, fa, attr, argv, envp);
}

extern "C" int posix_spawnp(pid_t *pid, const char *file, const posix_spawn_file_actions_t *fa,
		const posix_spawnattr_t *attr, char *const argv[], char *const envp[]) {
	static spawn_fn real;
	if (!real)
		real = (spawn_fn)real_fn("posix_spawnp");
	escape_fds(false);
	return real(pid, file, fa, attr, argv, envp);
}

/* the child gets fd even if it is close-on-exec */
extern "C" int posix_spawn_file_actions_adddup2(posix_spawn_file_actions_t *fa, int fd, int nfd) {
	static int (*real)(posix_spawn_file_actions_t *, int, int);
	if (!real)
		real = (int (*)(posix_spawn_file_actions_t *, int, int))real_fn("posix_spawn_file_actions_adddup2");
	if (modelled() && fd >= 0 && fd < FDM_MAX && fd_chan[fd] != 0)
		chan_escape(fd_chan[fd] - 1);
	return real(fa, fd, nfd);
}

/* glibc's system and popen spawn internally, bypassing the wrappers */
extern "C" int system(const char *cmd) {
	static int (*real)(const char *);
	if (!real)
		real = (int (*)(const char *))real_fn("system");
	escape_fds(true);
	return real(cmd);
}

extern "C" FILE *popen(const char *cmd, const char *mode) {
	static FILE *(*real)(const char *, const char *);
	if (!real)
		real = (FILE *(*)(const char *, const char *))real_fn("popen");
	escape_fds(true);
	return real(cmd, mode);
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

static ssize_t chan_write(struct channel *c, int fd, const void *buf, size_t n,
		const struct iovec *iov = NULL, int iovcnt = 0)
{
	static ssize_t (*real_writev)(int, const struct iovec *, int);
	if (!real_writev)
		real_writev = (ssize_t (*)(int, const struct iovec *, int))real_fn("writev");
	uint64_t v = model_rmwr_action_helper(&c->word, O_ACQREL, "write");
	ssize_t r = iov ? real_writev(fd, iov, iovcnt) : real_write(fd, buf, n);
	if (iov && r >= 8 && iovcnt > 0 && iov[0].iov_len >= 8)
		buf = iov[0].iov_base;	/* an eventfd's value */
	int e = errno;
	uint64_t nv = v;
	if (r > 0) {
		uint64_t add = c->kind == CH_PIPE ? (uint64_t)r : (n >= 8 ? *(const uint64_t *)buf : 0);
		uint64_t cnt = v & CH_COUNT;
		cnt = (add > CH_COUNT - cnt) ? CH_COUNT : cnt + add;
		nv = (v & (CH_CLOSED | CH_ESC)) | cnt;
	}
	model_rmw_action_helper(&c->word, nv, O_ACQREL, "write");
	c->word = nv;
	if (r > 0)
		chan_changed();
	errno = e;
	return r;
}

int model_nanosleep(const struct timespec *rqtp, struct timespec *rmtp);

static int real_poll(struct pollfd *p, nfds_t n, int timeout)
{
	static int (*real)(struct pollfd *, nfds_t, int);
	if (!real)
		real = (int (*)(struct pollfd *, nfds_t, int))real_fn("poll");
	return real(p, n, timeout);
}

/** Does the kernel have something to read on fd (or EOF), now? */
static bool kernel_readable(int fd)
{
	struct pollfd p = { fd, POLLIN, 0 };
	return real_poll(&p, 1, 0) > 0;
}

/** The channel word (acquire).  Fuzzing: an RMW that leaves it as it is,
 *  which reads the latest value (every write of the word is an RMW), where
 *  a load could find it empty while the kernel has data. */
static uint64_t chan_load(struct channel *c, const char *pos)
{
	if (trust)
		return cds_atomic_load64(&c->word, O_ACQ, pos);
	uint64_t v = model_rmwr_action_helper(&c->word, O_ACQ, pos);
	model_rmw_action_helper(&c->word, v, O_ACQ, pos);
	return v;
}

uint32_t fdm_gen()
{
	return chan_gen;
}

void fdm_wait(uint32_t gen)
{
	syscall(SYS_futex, &chan_gen, FUTEX_WAIT_PRIVATE, gen, NULL, NULL, 0);
}

/** Wait (blocking descriptor) until the channel has data or EOF.  false:
 *  the channel left the model meanwhile (the kernel decides). */
static bool chan_wait_readable(struct channel *c, int fd)
{
	while (true) {
		uint32_t g = chan_gen;
		cds_block_region(BLOCK_PRIM);
		uint64_t v = chan_load(c, "read (wait)");
		if (c->escaped || (v & CH_ESC))
			return false;
		if (v != 0)
			return true;
		/* empty as far as this process's writes go: the kernel has
		 * data from a writer the model does not see (stdio, writev,
		 * another process)? */
		/* (-g: the load may read an older write; revisits decide) */
		if (trust)
			cds_assume(0, "read (blocked)");
		if (kernel_readable(fd)) {
			chan_escape((int)(c - chans));
			return false;
		}
		fdm_wait(g);
	}
}

static ssize_t esc_rw(struct channel *c, int fd, void *buf, size_t n, bool wr);

static ssize_t chan_read(struct channel *c, int fd, void *buf, size_t n)
{
	bool nonblock = (fcntl(fd, F_GETFL) & O_NONBLOCK) != 0;
	while (true) {
		if (!nonblock && !chan_wait_readable(c, fd))
			return esc_rw(c, fd, buf, n, false);
		uint64_t v = model_rmwr_action_helper(&c->word, O_ACQREL, "read");
		uint64_t cnt = v & CH_COUNT, nv = v;
		ssize_t r;
		int e = 0;
		if (v & CH_ESC) {
			model_rmw_action_helper(&c->word, v, O_ACQREL, "read");
			return esc_rw(c, fd, buf, n, false);
		} else if (c->kind != CH_PIPE && n < 8) {
			r = -1;
			e = EINVAL;
		} else if (cnt != 0 && !kernel_readable(fd)) {
			/* The model has data the kernel does not: another reader
			 * took it first.  -g: the read's place in the word's
			 * order differs from the order the reads ran in (two
			 * readers), so this execution cannot be run: cut it.
			 * Fuzzing: a reader the model does not see (stdio,
			 * readv): the channel leaves the model.  The real read
			 * would block the whole process. */
			model_rmw_action_helper(&c->word, v, O_ACQREL, "read");
			if (trust) {
				cds_block_region(BLOCK_NONE);
				cds_assume(0, "read (the kernel ran the reads in another order)");
			}
			chan_escape((int)(c - chans));
			return esc_rw(c, fd, buf, n, false);
		} else if (cnt == 0) {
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
		} else {
			r = real_read(fd, buf, n);
			e = errno;
			if (r > 0) {
				if (c->kind == CH_PIPE)
					nv = v - (uint64_t)r;
				else if (c->kind == CH_EFD_SEM)
					nv = v - 1;
				else
					nv = v & (CH_CLOSED | CH_ESC);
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
		return c->escaped ? esc_rw(c, fd, (void *)buf, n, true) : chan_write(c, fd, buf, n);
	return real_write(fd, buf, n);
}

/** A blocking read of a descriptor of a channel that left the model: wait
 *  until the kernel says it is readable, sleeping as a model thread in
 *  between, so that the other threads run (-g: until the event bound). */
static void fd_wait_kernel(int fd)
{
	while (true) {
		/* the writer is another process: give it 1 ms of real time
		 * (model sleeps take none) */
		struct pollfd p = { fd, POLLIN, 0 };
		/* fuzzing, and no other thread can run: wait in the kernel, as
		 * natively (sleeping in slices forever made memory grow) */
		bool alone = !trust && !model->get_execution()->others_can_run(thread_current_id());
		if (real_poll(&p, 1, alone ? -1 : 1) != 0)
			return;		/* data, EOF or an error: read() says */
		if (trust && trust->spinOverBound(thread_current_id())) {
			/* waits on another process: not checkable */
			cds_block_region(BLOCK_NONE);
			cds_assume(0, "read (waits forever)");
		}
		struct timespec slice = { 0, 1000000 };
		model_nanosleep(&slice, NULL);	/* the model's THREAD_SLEEP */
	}
}

/** Write or read a channel that left the model: the kernel does it, and
 *  an acq_rel RMW of the word that leaves it unchanged keeps this
 *  process's writes synchronizing with the reads that may consume them. */
static ssize_t esc_rw(struct channel *c, int fd, void *buf, size_t n, bool wr)
{
	bool wait = !wr && !(fcntl(fd, F_GETFL) & O_NONBLOCK);
	uint64_t v;
	while (true) {
		if (wait)
			fd_wait_kernel(fd);
		v = model_rmwr_action_helper(&c->word, O_ACQREL, wr ? "write" : "read");
		/* the RMW let other threads run: one may have taken the data */
		if (!wait || kernel_readable(fd))
			break;
		model_rmw_action_helper(&c->word, v, O_ACQREL, "read");
	}
	ssize_t r = wr ? real_write(fd, buf, n) : real_read(fd, buf, n);
	int e = errno;
	model_rmw_action_helper(&c->word, v, O_ACQREL, wr ? "write" : "read");
	c->word = v;
	errno = e;
	return r;
}

extern "C" ssize_t read(int fd, void *buf, size_t n) {
	struct channel *c = chan_of(fd);
	if (c != NULL && !fd_writer[fd])
		return c->escaped ? esc_rw(c, fd, buf, n, false) : chan_read(c, fd, buf, n);
	return real_read(fd, buf, n);
}

/* fortified programs (_FORTIFY_SOURCE) */
extern "C" ssize_t __read_chk(int fd, void *buf, size_t n, size_t buflen) {
	return read(fd, buf, n);
}

/* ------------------------------------------------------------------ */
/* reads, writes and closes the model would not see                     */
/* ------------------------------------------------------------------ */

extern "C" ssize_t writev(int fd, const struct iovec *iov, int iovcnt) {
	static ssize_t (*real)(int, const struct iovec *, int);
	if (!real)
		real = (ssize_t (*)(int, const struct iovec *, int))real_fn("writev");
	struct channel *c = chan_of(fd);
	if (c != NULL && !c->escaped && fd_writer[fd] == (c->kind == CH_PIPE))
		return chan_write(c, fd, NULL, 0, iov, iovcnt);
	if (c != NULL && c->escaped) {
		/* as esc_rw */
		uint64_t v = model_rmwr_action_helper(&c->word, O_ACQREL, "writev");
		ssize_t r = real(fd, iov, iovcnt);
		int e = errno;
		model_rmw_action_helper(&c->word, v, O_ACQREL, "writev");
		errno = e;
		return r;
	}
	return real(fd, iov, iovcnt);
}

extern "C" ssize_t readv(int fd, const struct iovec *iov, int iovcnt) {
	static ssize_t (*real)(int, const struct iovec *, int);
	if (!real)
		real = (ssize_t (*)(int, const struct iovec *, int))real_fn("readv");
	chan_escape_fd(fd);	/* rare: the kernel decides */
	return real(fd, iov, iovcnt);
}

/* stdio on a channel: glibc writes, reads and closes it internally */
extern "C" FILE *fdopen(int fd, const char *mode) {
	static FILE *(*real)(int, const char *);
	if (!real)
		real = (FILE *(*)(int, const char *))real_fn("fdopen");
	if (modelled())
		fd_forget(fd);
	return real(fd, mode);
}

extern "C" int vdprintf(int fd, const char *fmt, va_list ap) {
	static int (*real)(int, const char *, va_list);
	if (!real)
		real = (int (*)(int, const char *, va_list))real_fn("vdprintf");
	chan_escape_fd(fd);
	return real(fd, fmt, ap);
}

extern "C" int dprintf(int fd, const char *fmt, ...) {
	va_list ap;
	va_start(ap, fmt);
	int r = vdprintf(fd, fmt, ap);
	va_end(ap);
	return r;
}

#define ESCAPE2(ret, name, params, args, a, b) \
extern "C" ret name params { \
	static ret (*real) params; \
	if (!real) \
		real = (ret (*) params)real_fn(#name); \
	chan_escape_fd(a); \
	chan_escape_fd(b); \
	return real args; \
}
ESCAPE2(ssize_t, splice, (int fi, loff_t *oi, int fo, loff_t *oo, size_t n, unsigned int f),
	(fi, oi, fo, oo, n, f), fi, fo)
ESCAPE2(ssize_t, tee, (int fi, int fo, size_t n, unsigned int f), (fi, fo, n, f), fi, fo)
ESCAPE2(ssize_t, vmsplice, (int fd, const struct iovec *iov, size_t n, unsigned int f),
	(fd, iov, n, f), fd, -1)
ESCAPE2(ssize_t, sendfile, (int fo, int fi, off_t *off, size_t n), (fo, fi, off, n), fo, fi)
ESCAPE2(ssize_t, copy_file_range, (int fi, loff_t *oi, int fo, loff_t *oo, size_t n, unsigned int f),
	(fi, oi, fo, oo, n, f), fi, fo)

extern "C" int close_range(unsigned int first, unsigned int last, int flags) {
	static int (*real)(unsigned int, unsigned int, int);
	if (!real)
		real = (int (*)(unsigned int, unsigned int, int))real_fn("close_range");
	int r = real(first, last, flags);
	if (r == 0 && modelled() && !(flags & CLOSE_RANGE_CLOEXEC))
		for (unsigned int fd = first;fd <= last && fd < FDM_MAX;fd++)
			if (fd_chan[fd] != 0)
				fd_detach((int)fd);
	return r;
}

extern "C" void closefrom(int lowfd) {
	static void (*real)(int);
	if (!real)
		real = (void (*)(int))real_fn("closefrom");
	if (modelled())
		for (int fd = lowfd < 0 ? 0 : lowfd;fd < FDM_MAX;fd++)
			if (fd_chan[fd] != 0)
				fd_detach(fd);
	real(lowfd);
}

/* fcntl(F_DUPFD, F_DUPFD_CLOEXEC) duplicates a descriptor */
static int fcntl_common(int (*real)(int, int, ...), int fd, int cmd, va_list ap)
{
	void *arg = va_arg(ap, void *);
	int r = real(fd, cmd, arg);
	if (r >= 0 && (cmd == F_DUPFD || cmd == F_DUPFD_CLOEXEC))
		dup_attach(fd, r);
	return r;
}

extern "C" int fcntl(int fd, int cmd, ...) {
	static int (*real)(int, int, ...);
	if (!real)
		real = (int (*)(int, int, ...))real_fn("fcntl");
	va_list ap;
	va_start(ap, cmd);
	int r = fcntl_common(real, fd, cmd, ap);
	va_end(ap);
	return r;
}

extern "C" int fcntl64(int fd, int cmd, ...) {
	static int (*real)(int, int, ...);
	if (!real)
		real = (int (*)(int, int, ...))real_fn("fcntl64");
	va_list ap;
	va_start(ap, cmd);
	int r = fcntl_common(real, fd, cmd, ap);
	va_end(ap);
	return r;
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

bool fdm_modelled(int fd)
{
	struct channel *c = chan_of(fd);
	return c != NULL && !fd_writer[fd] && !c->escaped;
}

int fdm_readable(int fd, bool kernel_in)
{
	struct channel *c = chan_of(fd);
	if (c == NULL || fd_writer[fd] || c->escaped)
		return -1;
	uint64_t v = chan_load(c, "poll");
	if (v & CH_ESC)
		return -1;
	if (v == 0 && kernel_in && !trust) {
		/* data from a writer the model does not see */
		chan_escape((int)(c - chans));
		return -1;
	}
	int r = 0;
	if (v & CH_COUNT)
		r |= FDM_IN;
	if (v & CH_CLOSED)
		r |= FDM_HUP;
	return r;
}
