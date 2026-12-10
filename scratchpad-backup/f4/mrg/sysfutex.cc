/* Synchronization that bypasses pthreads: raw futex syscalls, POSIX
 * semaphores, and the glibc pthread functions that take a pthread_t.
 *
 * Futexes.  Qt (QMutex, QWaitCondition, QSemaphore), GLib (GMutex, GCond)
 * and libstdc++ (atomic<T>::wait, counting_semaphore) call
 * syscall(SYS_futex, ...) through libc's syscall() wrapper.  Under the model
 * only one thread runs at a time, so a real FUTEX_WAIT would block the
 * process.  Each futex word gets a model mutex and condition variable: a
 * waiter takes the mutex, re-checks the word, and waits on the condition;
 * a waker takes the mutex and notifies.  Since the waker takes the mutex,
 * a wake cannot fall between the waiter's check and its wait.  The accesses
 * to the word itself are made by uninstrumented library code; the mutex
 * gives the wake-to-wait happens-before edge.
 *
 * Semaphores are a counter guarded by the same kind of mutex/condition pair.
 *
 * pthread_t.  The model hands out its own small thread numbers as pthread_t
 * values (pthread_create, pthread_self).  glibc functions that dereference
 * a pthread_t (affinity, names, scheduling, signals) would crash on them,
 * so they are wrapped to translate a model number to the real thread that
 * runs that model thread.
 */
#include <dlfcn.h>
#include <errno.h>
#include <limits.h>
#include <linux/futex.h>
#include <pthread.h>
#include <sched.h>
#include <semaphore.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

#include "common.h"
#include "model.h"
#include "execution.h"
#include "threads-model.h"
#include "mymemory.h"
#include "trust.h"
#include "datarace.h"
#include "cmodelint.h"

/* ------------------------------------------------------------------ */
/* Per-address model mutex + condition variable                         */
/* ------------------------------------------------------------------ */

struct waitq {
	uintptr_t addr;
	pthread_mutex_t m;
	pthread_cond_t c;
	int waiters;	/* waiting, and not picked by a wake yet */
	int signals;	/* picked by a wake, not returned yet */
	struct waitq *next;
};

#define WQ_BUCKETS 1024
/* Every execution runs in a fresh child forked from the snapshot, so this
 * table (in model memory) starts empty in each execution as long as it is
 * first used after the snapshot. */
static struct waitq *wq_table[WQ_BUCKETS];

static struct waitq *wq_get(uintptr_t addr)
{
	size_t b = (addr >> 2) % WQ_BUCKETS;
	for (struct waitq *q = wq_table[b];q;q = q->next)
		if (q->addr == addr)
			return q;
	struct waitq *q = (struct waitq *)model_calloc(1, sizeof(*q));
	q->addr = addr;
	pthread_mutex_init(&q->m, NULL);
	pthread_cond_init(&q->c, NULL);
	q->next = wq_table[b];
	wq_table[b] = q;
	return q;
}

/* deadline: CLOCK_MONOTONIC nanoseconds, or 0 for none.  Waiters and
 * wakes count anonymously: a wake picks up to n of the waiters not picked
 * yet and returns how many; a waiter that returns takes a pick if there is
 * one, and otherwise (a timeout, or a spurious wakeup) leaves unpicked.
 * Since the condition variable chooses whom it wakes, the waiter that
 * takes a pick may not be the one the wake signalled, but the counts stay
 * right: waiters + signals threads are inside wq_wait. */
static int wq_wait(struct waitq *q, uint64_t deadline)
{
	int r = 0;
	q->waiters++;
	if (deadline) {
		struct timespec ts = { (time_t)(deadline / 1000000000), (long)(deadline % 1000000000) };
		r = pthread_cond_clockwait(&q->c, &q->m, CLOCK_MONOTONIC, &ts);
	} else {
		pthread_cond_wait(&q->c, &q->m);
	}
	if (q->signals > 0) {
		q->signals--;
		r = 0;
	} else
		q->waiters--;
	return r;
}

/** Wake up to n waiters (q->m held); returns how many it picked. */
static long wq_wake(struct waitq *q, long n)
{
	long k = n < q->waiters ? n : q->waiters;
	if (k <= 0)
		return 0;
	q->waiters -= k;
	q->signals += k;
	if (q->waiters == 0)
		pthread_cond_broadcast(&q->c);
	else
		for (long i = 0;i < k;i++)
			pthread_cond_signal(&q->c);
	return k;
}

static uint64_t now_ns(clockid_t clk)
{
	return model_now_ns(clk);
}

static uint64_t ts_ns(const struct timespec *t)
{
	return (uint64_t)t->tv_sec * 1000000000 + t->tv_nsec;
}

/* ------------------------------------------------------------------ */
/* syscall(SYS_futex, ...)                                              */
/* ------------------------------------------------------------------ */

typedef long (*syscall_fn)(long, ...);
static syscall_fn real_syscall_p;

static long real_syscall6(long n, long a, long b, long c, long d, long e, long f)
{
	if (!real_syscall_p)
		real_syscall_p = (syscall_fn)dlsym(RTLD_NEXT, "syscall");
	return real_syscall_p(n, a, b, c, d, e, f);
}

static long futex_ret(long r)
{
	if (r < 0) {
		errno = (int)-r;
		return -1;
	}
	return r;
}

static long wake(uintptr_t addr, long n)
{
	struct waitq *q = wq_get(addr);
	pthread_mutex_lock(&q->m);
	long woken = wq_wake(q, n);
	pthread_mutex_unlock(&q->m);
	return woken;
}

/* FUTEX_WAKE_OP's operation on uaddr2, as the kernel does it
 * (futex_atomic_op_inuser): oparg and cmparg are signed 12-bit fields.  The
 * read-modify-write is a model RMW (acq_rel), so the program's atomic
 * accesses to the word see it, in both modes.  Returns the comparison. */
static int wakeop_apply(uint32_t *uaddr2, uint32_t encoded)
{
	uint32_t op = (encoded >> 28) & 7, cmp = (encoded >> 24) & 15;
	int32_t oparg = (int32_t)(encoded << 8) >> 20;
	int32_t cmparg = (int32_t)(encoded << 20) >> 20;
	if ((encoded >> 28) & 8)	/* FUTEX_OP_OPARG_SHIFT */
		oparg = 1 << (oparg & 31);
	const char *pos = "futex wake_op";
	uint32_t old = (uint32_t)model_rmwr_sized_action_helper(uaddr2, 4, sizeof(*uaddr2), pos), nv = old;
	switch (op) {
	case FUTEX_OP_SET: nv = oparg; break;
	case FUTEX_OP_ADD: nv = old + oparg; break;
	case FUTEX_OP_OR: nv = old | oparg; break;
	case FUTEX_OP_ANDN: nv = old & ~oparg; break;
	case FUTEX_OP_XOR: nv = old ^ oparg; break;
	}
	model_rmw_action_helper(uaddr2, nv, 4, pos);	/* the model stores nv */
	switch (cmp) {
	case FUTEX_OP_CMP_EQ: return (int32_t)old == cmparg;
	case FUTEX_OP_CMP_NE: return (int32_t)old != cmparg;
	case FUTEX_OP_CMP_LT: return (int32_t)old < cmparg;
	case FUTEX_OP_CMP_LE: return (int32_t)old <= cmparg;
	case FUTEX_OP_CMP_GT: return (int32_t)old > cmparg;
	case FUTEX_OP_CMP_GE: return (int32_t)old >= cmparg;
	}
	return 0;
}

/* TruSt mode (-g): futexes and semaphores are encoded with model atomics on
 * the program's own word, as GenMC does, so that every value the program
 * sees is an event in the execution graph and replays agree with it.
 * A futex also has a wake word (futex_seq, a static table indexed by a
 * hash of the address, so its address is the same in every execution):
 *  - FUTEX_WAIT reads the wake word (acquire: its registration), then the
 *    futex word (acquire); a different value returns EAGAIN.  Otherwise
 *    it waits for a wake: it reads the wake word again and blocks the
 *    thread (assume) unless that read sees a later wake; a later wake
 *    revisits the read.  A wait with a timeout times out instead (the
 *    reads' reads-from choices explore both); a timeout that repeats the
 *    thread's previous one with no write in between blocks (trust.h);
 *  - FUTEX_WAKE exchanges in a fresh value (acq_rel) to the wake word: it wakes
 *    every waiter that registered before it (a futex waiter may wake
 *    spuriously, so waking more than asked is allowed).  A waiter whose
 *    reads see the last write to the wake word and to the futex word and
 *    still wait is a lost wakeup: the execution is reported as a deadlock;
 *  - FUTEX_WAKE_OP does its operation on uaddr2 and wakes uaddr (and
 *    uaddr2 if the comparison holds); FUTEX_REQUEUE and FUTEX_CMP_REQUEUE
 *    (after its comparison, EAGAIN) wake uaddr.
 * Both a wait and a wake begin with a seq_cst fence, the kernel's full
 * barriers.  Wakes return 0: how many waiters a wake picks is not modelled.  Tables
 * of the hash share a wake word, which only adds spurious wakeups.
 * Memory order indices: 2 acquire, 3 release, 4 acq_rel. */
#define T_ACQ 2
#define T_REL 3
#define T_ACQREL 4

/** A futex wait's timeout as a monotonic deadline (0: none). */
static uint64_t futex_deadline(int cmd, int op, const struct timespec *timeout)
{
	uint64_t deadline = 0;
	if (timeout) {
		if (cmd == FUTEX_WAIT)		/* relative, monotonic */
			deadline = now_ns(CLOCK_MONOTONIC) + ts_ns(timeout);
		else if (op & FUTEX_CLOCK_REALTIME) {
			int64_t d = (int64_t)ts_ns(timeout) - (int64_t)now_ns(CLOCK_REALTIME);
			deadline = now_ns(CLOCK_MONOTONIC) + (d > 0 ? d : 0);
		} else
			deadline = ts_ns(timeout);
		if (deadline == 0)
			deadline = 1;
	}
	return deadline;
}

#define FSEQ_WORDS 1024
static uint64_t futex_seq[FSEQ_WORDS];
#define FSEQ_THREADS 4096
static uint32_t futex_wakes[FSEQ_THREADS];	/* per canonical thread */

static uint64_t *futex_seq_word(const void *addr)
{
	return &futex_seq[((uintptr_t)addr >> 2) % FSEQ_WORDS];
}

static void trust_wake(const void *addr)
{
	cds_atomic_thread_fence(5, "futex wake");	/* the kernel's smp_mb */
	int c = trust->canonicalId(thread_current_id());
	uint32_t k = (c >= 0 && c < FSEQ_THREADS) ? ++futex_wakes[c] : 0;
	/* a value no other wake stores: the waiter tells a wake from its
	 * registration by the value */
	uint64_t *w = futex_seq_word(addr), nv = ((uint64_t)(uint32_t)c << 32) | k;
	/* an exchange (acq_rel), not a store: the wakes are then totally
	 * ordered, so a waiter whose read sees the last of them is not
	 * blocked by one that is merely unordered with another wake (two
	 * wakers gave a false deadlock) */
	model_rmwr_sized_action_helper(w, T_ACQREL, sizeof(*w), "futex wake");
	model_rmw_action_helper(w, nv, T_ACQREL, "futex wake");
	*w = nv;
}

static long trust_futex(uint32_t *uaddr, int cmd, uint32_t val, const struct timespec *timeout,
		uint32_t *uaddr2, uint32_t val3, int op)
{
	switch (cmd) {
	case FUTEX_WAIT:
	case FUTEX_WAIT_BITSET: {
		TrustMark mark = timeout ? trust_timeout_mark() : TrustMark();
		/* the kernel's smp_mb before it reads the word (futex.c's
		 * ordering comment): with the one in the wake, a waiter that
		 * announced itself before checking (libstdc++'s _M_wait count,
		 * glibc's waiter flags) and a waker that changed the word
		 * before looking for waiters cannot both miss each other */
		cds_atomic_thread_fence(5, "futex wait");
		uint64_t reg = cds_atomic_load64(futex_seq_word(uaddr), T_ACQ, "futex wait");
		if (cds_atomic_load32(uaddr, T_ACQ, "futex wait") != val)
			return futex_ret(-EAGAIN);
		if (timeout) {
			/* a repeated timeout blocks instead */
			trust_timeout(uaddr, mark, "futex wait (repeated timeout)");
			trust->timePasses(thread_current_id(), futex_deadline(cmd, op, timeout));
			return futex_ret(-ETIMEDOUT);
		}
		/* only this read decides whether the block is a deadlock (a
		 * lost wakeup) */
		cds_block_region(BLOCK_PRIM);
		if (cds_atomic_load64(futex_seq_word(uaddr), T_ACQ, "futex wait (woken?)") != reg)
			return 0;
		cds_assume(0, "futex wait (blocked)");
		return 0;
	}
	case FUTEX_WAKE_OP: {
		int hit = wakeop_apply(uaddr2, val3);
		trust_wake(uaddr);
		if (hit)
			trust_wake(uaddr2);
		return 0;
	}
	case FUTEX_CMP_REQUEUE:
		if (cds_atomic_load32(uaddr, T_ACQ, "futex cmp_requeue") != val3)
			return futex_ret(-EAGAIN);
		trust_wake(uaddr);
		return 0;
	case FUTEX_WAKE:
	case FUTEX_WAKE_BITSET:
	case FUTEX_REQUEUE:
		trust_wake(uaddr);
		return 0;
	default:
		model_print("C11Tester: unsupported futex operation %d\n", cmd);
		return futex_ret(-ENOSYS);
	}
}

static long model_futex(uint32_t *uaddr, int op, uint32_t val,
		const struct timespec *timeout, uint32_t *uaddr2, uint32_t val3)
{
	int cmd = op & FUTEX_CMD_MASK;
	if (trust)
		return trust_futex(uaddr, cmd, val, timeout, uaddr2, val3, op);
	switch (cmd) {
	case FUTEX_WAIT:
	case FUTEX_WAIT_BITSET: {
		uint64_t deadline = futex_deadline(cmd, op, timeout);
		struct waitq *q = wq_get((uintptr_t)uaddr);
		pthread_mutex_lock(&q->m);
		if (__atomic_load_n(uaddr, __ATOMIC_SEQ_CST) != val) {
			pthread_mutex_unlock(&q->m);
			return futex_ret(-EAGAIN);
		}
		int r = wq_wait(q, deadline);
		pthread_mutex_unlock(&q->m);
		return futex_ret(r == ETIMEDOUT ? -ETIMEDOUT : 0);
	}
	case FUTEX_WAKE:
	case FUTEX_WAKE_BITSET:
		return wake((uintptr_t)uaddr, val > INT_MAX ? INT_MAX : val);
	case FUTEX_WAKE_OP: {
		long n2 = (long)(uintptr_t)timeout;	/* val2 is passed in the timeout slot */
		int hit = wakeop_apply(uaddr2, val3);
		long w = wake((uintptr_t)uaddr, val);
		if (hit)
			w += wake((uintptr_t)uaddr2, n2);
		return w;
	}
	case FUTEX_REQUEUE:
	case FUTEX_CMP_REQUEUE:
		/* requeueing is an optimization of waking all: waiters re-check */
		if (cmd == FUTEX_CMP_REQUEUE && __atomic_load_n(uaddr, __ATOMIC_SEQ_CST) != val3)
			return futex_ret(-EAGAIN);
		return wake((uintptr_t)uaddr, INT_MAX);
	default:
		model_print("C11Tester: unsupported futex operation %d\n", cmd);
		return futex_ret(-ENOSYS);
	}
}

/* Under the model every thread runs on the one kernel thread, so the
 * kernel thread id would be the same for all of them; code that records
 * an owner's tid (libc++abi's guard for function-local statics, recursive
 * lock owners) then takes another thread for itself.  Each model thread
 * gets its own id: the process id for the main thread (as natively), and
 * an id above the kernel's pid_max (2^22) for the others. */
static long model_gettid()
{
	int id = id_to_int(thread_current()->get_id());
	if (id <= 1)
		return real_syscall6(SYS_getpid, 0, 0, 0, 0, 0, 0);
	return 0x40000000L + id;
}

static bool model_owns_tid()
{
	return model && !GET_MODEL_FLAG && thread_current() != NULL;
}

extern "C" pid_t gettid(void)
{
	if (model_owns_tid())
		return (pid_t)model_gettid();
	return (pid_t)real_syscall6(SYS_gettid, 0, 0, 0, 0, 0, 0);
}

extern "C" long syscall(long number, ...)
{
	va_list ap;
	va_start(ap, number);
	long a = va_arg(ap, long), b = va_arg(ap, long), c = va_arg(ap, long);
	long d = va_arg(ap, long), e = va_arg(ap, long), f = va_arg(ap, long);
	va_end(ap);
	if (number == SYS_futex && model && !GET_MODEL_FLAG && thread_current() != NULL) {
		TRUST_SITE();
		return model_futex((uint32_t *)a, (int)b, (uint32_t)c,
			(const struct timespec *)d, (uint32_t *)e, (uint32_t)f);
	}
	if (number == SYS_gettid && model_owns_tid())
		return model_gettid();
	return real_syscall6(number, a, b, c, d, e, f);
}

/* ------------------------------------------------------------------ */
/* POSIX semaphores                                                     */
/* ------------------------------------------------------------------ */

/* The count lives in the sem_t; the queue is found by the sem_t's
 * address. */
static uint32_t *sem_count(sem_t *s)
{
	return (uint32_t *)s;
}

int sem_init(sem_t *s, int pshared, unsigned int value)
{
	createModelIfNotExist();
	memset(s, 0, sizeof(*s));
	*sem_count(s) = value;
	/* -g: the count is a store event.  A plain store would not be in the
	 * execution graph: re-initializing a semaphore that was used before
	 * left the earlier atomic writes as the only values a later wait
	 * could read, and lost every execution that depends on the new
	 * count.  Relaxed: initialization synchronizes nothing; the program
	 * must order it before the semaphore's use. */
	if (trust) {
		resetShadow(s, sizeof(uint32_t));
		cds_atomic_store32(sem_count(s), value, 0, "sem_init");
	}
	return 0;
}

/* -g: sem_wait is a read and a CAS that decrements a positive count,
 * retried while the count read is positive; a zero count blocks (assume),
 * or fails for trywait and timed waits; sem_post is an increment.  All are
 * seq_cst: POSIX lists the semaphore functions among those that
 * synchronize memory, and fuzzing mode runs them under a model mutex, so
 * store buffering through two semaphores (post a, trywait b || post b,
 * trywait a, both failing) is forbidden in both modes.  A failure that
 * repeats the thread's previous one at this semaphore with no write in
 * between blocks instead (the timeout rule, trust.h): a trywait or timed
 * wait retry loop with nothing else in it is a spin loop. */
#define T_SC 5
static int trust_sem_wait(sem_t *s, bool may_fail, int err)
{
	uint32_t v;
	TrustMark mark = may_fail ? trust_timeout_mark() : TrustMark();
	/* A CAS that loses a race (another sem_wait or a sem_post wrote in
	 * between) leaves the count possibly positive.  A call that may fail
	 * retries, since failing would be spurious.  A blocking sem_wait
	 * blocks instead: exploration revisits its read with the newer value,
	 * where the CAS succeeds, so retrying would only repeat executions. */
	while (cds_block_region(BLOCK_PRIM), (v = cds_atomic_load32(sem_count(s), T_SC, "sem_wait")) != 0) {
		if (cds_atomic_compare_exchange32_v1(sem_count(s), v, v - 1, T_SC, T_SC, "sem_wait") == v)
			return 0;
		if (!may_fail)
			break;
	}
	if (may_fail) {
		/* a repeated failure blocks instead */
		trust_timeout(s, mark, err == ETIMEDOUT ? "sem_timedwait (repeated timeout)"
									: "sem_trywait (repeated failure)");
		errno = err;
		return -1;
	}
	cds_assume(0, "sem_wait (blocked)");
	return 0;
}

int sem_destroy(sem_t *s)
{
	return 0;
}

static int sem_wait_until(sem_t *s, uint64_t deadline, bool try_only)
{
	/* before testing trust: a first model call here must not take the
	 * fuzzing path in -g */
	createModelIfNotExist();
	if (trust) {
		int r = trust_sem_wait(s, try_only || deadline != 0, try_only ? EAGAIN : ETIMEDOUT);
		if (r != 0 && !try_only && deadline > 1)
			trust->timePasses(thread_current_id(), deadline);
		return r;
	}
	struct waitq *q = wq_get((uintptr_t)s);
	pthread_mutex_lock(&q->m);
	while (*sem_count(s) == 0) {
		if (try_only) {
			pthread_mutex_unlock(&q->m);
			errno = EAGAIN;
			return -1;
		}
		if (wq_wait(q, deadline) == ETIMEDOUT && *sem_count(s) == 0) {
			pthread_mutex_unlock(&q->m);
			errno = ETIMEDOUT;
			return -1;
		}
	}
	(*sem_count(s))--;
	pthread_mutex_unlock(&q->m);
	return 0;
}

int sem_wait(sem_t *s)
{
	return sem_wait_until(s, 0, false);
}

int sem_trywait(sem_t *s)
{
	return sem_wait_until(s, 0, true);
}

int sem_timedwait(sem_t *s, const struct timespec *abstime)
{
	TRUST_SITE();
	int64_t d = (int64_t)ts_ns(abstime) - (int64_t)now_ns(CLOCK_REALTIME);
	uint64_t deadline = now_ns(CLOCK_MONOTONIC) + (d > 0 ? d : 0);
	return sem_wait_until(s, deadline ? deadline : 1, false);
}

int sem_clockwait(sem_t *s, clockid_t clk, const struct timespec *abstime)
{
	TRUST_SITE();
	uint64_t deadline;
	if (clk == CLOCK_MONOTONIC)
		deadline = ts_ns(abstime);
	else {
		int64_t d = (int64_t)ts_ns(abstime) - (int64_t)now_ns(clk);
		deadline = now_ns(CLOCK_MONOTONIC) + (d > 0 ? d : 0);
	}
	return sem_wait_until(s, deadline ? deadline : 1, false);
}

int sem_post(sem_t *s)
{
	createModelIfNotExist();
	if (trust) {
		cds_atomic_fetch_add32(sem_count(s), 1, T_SC, "sem_post");
		return 0;
	}
	struct waitq *q = wq_get((uintptr_t)s);
	pthread_mutex_lock(&q->m);
	(*sem_count(s))++;
	wq_wake(q, 1);
	pthread_mutex_unlock(&q->m);
	return 0;
}

int sem_getvalue(sem_t *s, int *sval)
{
	createModelIfNotExist();
	if (trust) {
		*sval = (int)cds_atomic_load32(sem_count(s), T_SC, "sem_getvalue");
		return 0;
	}
	*sval = (int)*sem_count(s);
	return 0;
}

/* ------------------------------------------------------------------ */
/* pthread_t translation                                                */
/* ------------------------------------------------------------------ */

static pthread_t main_real_thread;
static char process_name[16];

static void *real_fn(const char *name)
{
	return dlsym(RTLD_NEXT, name);
}

/* Called when the model is created, on the program's initial thread. */
void record_main_real_thread()
{
	pthread_t (*self)(void) = (pthread_t (*)(void))real_fn("pthread_self");
	main_real_thread = self();
	int (*getname)(pthread_t, char *, size_t) =
		(int (*)(pthread_t, char *, size_t))real_fn("pthread_getname_np");
	if (getname(main_real_thread, process_name, sizeof(process_name)) != 0)
		process_name[0] = '\0';
}

const char *default_thread_name()
{
	return process_name;
}

static pthread_t real_self()
{
	pthread_t (*self)(void) = (pthread_t (*)(void))real_fn("pthread_self");
	return self();
}

/* A model thread number to the real thread running it.  Anything that is
 * not a model number (a real handle from before the model, or from
 * uninstrumented code) is passed through.  A model thread has a real
 * thread only from its first run (setup_context) until it finishes;
 * otherwise *live is false and the current real thread is returned, so
 * that queries answer for an existing thread instead of crashing. */
static pthread_t real_thread(pthread_t t, bool *live = NULL)
{
	if (live)
		*live = true;
	if (!model || t > 0xffff)
		return t;
	Thread *th = model->get_execution()->get_pthread(t);
	if (th == NULL)
		return t;
	if (th == thread_current())
		return real_self();
	if (th->thread != 0 && th->tls != NULL && !th->is_complete())
		return th->thread;
	if (live)
		*live = false;
	return real_self();
}

#define WRAP(ret, name, params, args)					\
	extern "C" ret name params {					\
		static ret (*real) params;				\
		if (!real)						\
			real = (ret (*) params)real_fn(#name);		\
		return real args;					\
	}

/* Setters and signals on a model thread that has no real thread (not
 * started yet, or finished): nothing to apply them to, succeed. */
#define WRAP_SET(name, params, t, args)					\
	extern "C" int name params {					\
		static int (*real) params;				\
		if (!real)						\
			real = (int (*) params)real_fn(#name);		\
		bool live;						\
		pthread_t rt = real_thread(t, &live);			\
		(void)rt;						\
		if (!live)						\
			return 0;					\
		return real args;					\
	}

WRAP(int, pthread_getaffinity_np, (pthread_t t, size_t n, cpu_set_t *s), (real_thread(t), n, s))
WRAP_SET(pthread_setaffinity_np, (pthread_t t, size_t n, const cpu_set_t *s), t, (rt, n, s))
WRAP(int, pthread_getschedparam, (pthread_t t, int *pol, struct sched_param *p), (real_thread(t), pol, p))
WRAP_SET(pthread_setschedparam, (pthread_t t, int pol, const struct sched_param *p), t, (rt, pol, p))
WRAP_SET(pthread_setschedprio, (pthread_t t, int prio), t, (rt, prio))
WRAP(int, pthread_getcpuclockid, (pthread_t t, clockid_t *c), (real_thread(t), c))
WRAP_SET(pthread_kill, (pthread_t t, int sig), t, (rt, sig))
WRAP_SET(pthread_sigqueue, (pthread_t t, int sig, const union sigval v), t, (rt, sig, v))

/* Names are kept by the model (Thread::name), not by the real threads:
 * model threads run on the program's initial real thread with the TLS of
 * a helper thread, so a real name set by one model thread would land on
 * another's (and the helper does not exist before the thread's first run
 * or after it finishes).  A thread starts with its creator's name, the
 * first one with the process's name. */
/* Each model thread runs on a real thread (TLS), whose stack is the
 * thread's stack: answer with the real thread's attributes.  The model's
 * own version filled only stackaddr and left the size and the cpuset
 * pointer as garbage, so V8's stack bounds were wrong and
 * pthread_attr_destroy freed a garbage pointer.  A model thread with no
 * live real thread (not started, finished) gets the caller's. */
extern "C" int pthread_getattr_np(pthread_t t, pthread_attr_t *attr)
{
	static int (*real)(pthread_t, pthread_attr_t *);
	if (!real)
		real = (int (*)(pthread_t, pthread_attr_t *))real_fn("pthread_getattr_np");
	return real(real_thread(t), attr);
}

extern "C" int pthread_setname_np(pthread_t t, const char *name)
{
	Thread *th = (model && t <= 0xffff) ? model->get_execution()->get_pthread(t) : NULL;
	if (th == NULL) {
		static int (*real)(pthread_t, const char *);
		if (!real)
			real = (int (*)(pthread_t, const char *))real_fn("pthread_setname_np");
		return real(t, name);
	}
	size_t len = strlen(name);
	if (len >= sizeof(th->name))
		return ERANGE;
	memcpy(th->name, name, len + 1);
	return 0;
}

extern "C" int pthread_getname_np(pthread_t t, char *buf, size_t n)
{
	Thread *th = (model && t <= 0xffff) ? model->get_execution()->get_pthread(t) : NULL;
	if (th == NULL) {
		static int (*real)(pthread_t, char *, size_t);
		if (!real)
			real = (int (*)(pthread_t, char *, size_t))real_fn("pthread_getname_np");
		return real(t, buf, n);
	}
	const char *name = th->name;
	size_t len = strlen(name);
	if (n <= len)
		return ERANGE;
	memcpy(buf, name, len + 1);
	return 0;
}

/* -g: whether a thread has finished must be an event of the execution
 * graph, or pthread_tryjoin_np would answer by the physical schedule: -g
 * runs the smallest thread first, so it always returned EBUSY when the
 * thread had not finished before, and never explored success.  Each thread
 * stores 1 (release) to its word, indexed by canonical id, just before it
 * finishes; tryjoin reads it (acquire), and the read's reads-from choice
 * explores both answers.  The words are static, so their addresses are the
 * same in every execution. */
#define TJ_WORDS 4096
static uint32_t tj_done[TJ_WORDS];

void trust_thread_done()
{
	if (!trust)
		return;
	int c = trust->canonicalId(thread_current_id());
	if (c > 0 && c < TJ_WORDS)
		cds_atomic_store32(&tj_done[c], 1, T_REL, "thread finish");
}

/* Joins with a timeout.  -g: as pthread_tryjoin_np, the read of the
 * thread's done word explores both answers; when it has not finished the
 * join times out (a timeout repeated too often blocks, trust.h).  Fuzzing:
 * wait (pausing) until the thread finishes or the deadline passes on the
 * virtual clock.  They used to wait as pthread_join does, so a join with a
 * grace period never timed out (review round 2, finding 3). */
static int timed_join(pthread_t t, void **ret, clockid_t clk, const struct timespec *abstime,
		const char *pos)
{
	if (abstime == NULL)	/* glibc: no timeout */
		return pthread_join(t, ret);
	if (abstime->tv_nsec < 0 || abstime->tv_nsec >= 1000000000)
		return EINVAL;
	createModelIfNotExist();
	int64_t d = (int64_t)ts_ns(abstime) - (int64_t)now_ns(clk);
	uint64_t deadline = now_ns(CLOCK_MONOTONIC) + (d > 0 ? d : 0);
	Thread *th = model->get_execution()->get_pthread(t);
	int c = (trust && th) ? trust->canonicalId(th->get_id()) : -1;
	if (c > 0 && c < TJ_WORDS) {
		TrustMark mark = trust_timeout_mark();
		if (cds_atomic_load32(&tj_done[c], T_ACQ, pos) == 0) {
			trust_timeout(&tj_done[c], mark, pos);
			trust->timePasses(thread_current_id(), deadline);
			return ETIMEDOUT;
		}
		return pthread_join(t, ret);
	}
	if (th != NULL && !trust) {
		while (!th->is_complete()) {
			if (now_ns(CLOCK_MONOTONIC) >= deadline)
				return ETIMEDOUT;
			model_retry_pause(deadline);	/* the thread can finish meanwhile */
		}
	}
	return pthread_join(t, ret);
}

extern "C" int pthread_timedjoin_np(pthread_t t, void **ret, const struct timespec *abstime)
{
	TRUST_SITE();
	return timed_join(t, ret, CLOCK_REALTIME, abstime, "pthread_timedjoin_np");
}

extern "C" int pthread_clockjoin_np(pthread_t t, void **ret, clockid_t clk,
		const struct timespec *abstime)
{
	TRUST_SITE();
	return timed_join(t, ret, clk, abstime, "pthread_clockjoin_np");
}

extern "C" int pthread_tryjoin_np(pthread_t t, void **ret)
{
	TRUST_SITE();
	Thread *th = model ? model->get_execution()->get_pthread(t) : NULL;
	int c = (trust && th) ? trust->canonicalId(th->get_id()) : -1;
	if (c > 0 && c < TJ_WORDS) {
		TrustMark mark = trust_timeout_mark();
		if (cds_atomic_load32(&tj_done[c], T_ACQ, "pthread_tryjoin_np") == 0) {
			/* a retry loop that observed nothing new blocks */
			trust_timeout(&tj_done[c], mark, "pthread_tryjoin_np (repeated EBUSY)");
			return EBUSY;
		}
		return pthread_join(t, ret);
	}
	if (th != NULL && !th->is_complete()) {
		sched_yield();	/* a scheduling point, so the thread can finish */
		if (!th->is_complete())
			return EBUSY;
	}
	return pthread_join(t, ret);
}


/* ------------------------------------------------------------------ */
/* Heap reuse (fuzzing mode): see ModelExecution::forget_range.          */
/* ------------------------------------------------------------------ */
extern "C" void __libc_free(void *);
extern "C" void *__libc_realloc(void *, size_t);
extern "C" size_t malloc_usable_size(void *);

static bool track_frees()
{
	return model && !trust && !GET_MODEL_FLAG && thread_current() != NULL;
}

extern "C" void free(void *p)
{
	if (p && track_frees()) {
		ENTER_MODEL_FLAG;
		model->get_execution()->forget_range(p, malloc_usable_size(p));
		EXIT_MODEL_FLAG;
	}
	__libc_free(p);
}

/* Unmapped, remapped or discarded pages: a later mapping (often at the
 * same address) or the discard gives zero-filled memory, so forget the
 * model state of the range as free does.  forget_range only visits the
 * touched parts of the shadow, so large ranges are cheap. */
static void forget_pages(void *p, size_t n)
{
	if (p && n && track_frees()) {
		ENTER_MODEL_FLAG;
		model->get_execution()->forget_range(p, n);
		EXIT_MODEL_FLAG;
	}
}

static size_t page_round(size_t n)
{
	size_t pg = (size_t)sysconf(_SC_PAGESIZE);
	return (n + pg - 1) & ~(pg - 1);
}

extern "C" int munmap(void *p, size_t n)
{
	static int (*real)(void *, size_t);
	if (!real)
		real = (int (*)(void *, size_t))real_fn("munmap");
	forget_pages(p, page_round(n));
	return real(p, n);
}

extern "C" void *mmap(void *p, size_t n, int prot, int flags, int fd, off_t off)
{
	static void *(*real)(void *, size_t, int, int, int, off_t);
	if (!real)
		real = (void *(*)(void *, size_t, int, int, int, off_t))real_fn("mmap");
	/* MAP_FIXED replaces whatever was mapped there */
	if (flags & MAP_FIXED)
		forget_pages(p, page_round(n));
	return real(p, n, prot, flags, fd, off);
}

extern "C" void *mmap64(void *p, size_t n, int prot, int flags, int fd, off_t off)
	__attribute__((alias("mmap")));

extern "C" void *mremap(void *p, size_t old, size_t n, int flags, ...)
{
	static void *(*real)(void *, size_t, size_t, int, ...);
	if (!real)
		real = (void *(*)(void *, size_t, size_t, int, ...))real_fn("mremap");
	void *fixed = NULL;
	if (flags & MREMAP_FIXED) {
		va_list ap;
		va_start(ap, flags);
		fixed = va_arg(ap, void *);
		va_end(ap);
		forget_pages(fixed, page_round(n));
	}
	void *q = real(p, old, n, flags, fixed);
	if (q == MAP_FAILED)
		return q;
	old = page_round(old);
	n = page_round(n);
	if (q != p) {
		/* moved: the old range is unmapped (unless MREMAP_DONTUNMAP,
		 * which leaves it zero-filled); the contents now live at q,
		 * plain to the model */
		forget_pages(p, old);
	} else if (n < old) {
		forget_pages((char *)p + n, old - n);
	}
	return q;
}

extern "C" int madvise(void *p, size_t n, int advice)
{
	static int (*real)(void *, size_t, int);
	if (!real)
		real = (int (*)(void *, size_t, int))real_fn("madvise");
	int r = real(p, n, advice);
	/* these discard the contents: the pages read as zero (or the file)
	 * afterwards */
	if (r == 0 && (advice == MADV_DONTNEED || advice == MADV_REMOVE || advice == MADV_FREE))
		forget_pages(p, page_round(n));
	return r;
}

extern "C" void *realloc(void *p, size_t n)
{
	if (!p || !track_frees())
		return __libc_realloc(p, n);
	size_t old = malloc_usable_size(p);
	void *q = __libc_realloc(p, n);
	if (q && q != p) {
		ENTER_MODEL_FLAG;
		model->get_execution()->forget_range(p, old);
		EXIT_MODEL_FLAG;
	}
	return q;
}
