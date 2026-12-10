#include <dlfcn.h>
#include "common.h"
#include <sys/syscall.h>
#include <unistd.h>
#include "threads-model.h"
#include "action.h"
#include "mypthread.h"

#include "snapshot-interface.h"
#include "datarace.h"

#include "mutex.h"
#include <condition_variable>

/* global "model" object */
#include "model.h"
#include "execution.h"
#include "trust.h"
#include "cmodelint.h"
#include <errno.h>
#include <string.h>
#include <limits.h>
#include <linux/futex.h>

/* The model compares timed-wait deadlines with CLOCK_MONOTONIC; convert a
 * deadline on another clock (CLOCK_REALTIME by default for condition
 * variables) by its distance from that clock's present. */
static uint64_t monotonic_deadline(clockid_t clk, const struct timespec *abstime)
{
	int64_t t = (int64_t)abstime->tv_sec * 1000000000 + abstime->tv_nsec;
	if (clk == CLOCK_MONOTONIC)
		return t;
	int64_t d = t - (int64_t)model_now_ns(clk);
	int64_t m = (int64_t)model_now_ns(CLOCK_MONOTONIC);
	return (uint64_t)(m + d < 0 ? 0 : m + d);
}

static uint64_t monotonic_now()
{
	return model_now_ns(CLOCK_MONOTONIC);
}

int pthread_create(pthread_t *t, const pthread_attr_t * attr,
									 pthread_start_t start_routine, void * arg) {
	createModelIfNotExist();
	struct pthread_params params = { start_routine, arg };

	/* seq_cst is just a 'don't care' parameter */
	model->switch_thread(new ModelAction(PTHREAD_CREATE, std::memory_order_seq_cst, t, (uint64_t)&params));

	return 0;
}

int pthread_join(pthread_t t, void **value_ptr) {
	ModelExecution *execution = model->get_execution();
	Thread *th = execution->get_pthread(t);

	model->switch_thread(new ModelAction(PTHREAD_JOIN, std::memory_order_seq_cst, th, id_to_int(th->get_id())));

	if ( value_ptr ) {
		// store return value
		void *rtval = th->get_pthread_return();
		*value_ptr = rtval;
	}
	return 0;
}

int pthread_detach(pthread_t t) {
	//Doesn't do anything
	//Return success
	return 0;
}

/* Take care of both pthread_yield and c++ thread yield */
int sched_yield() {
	if (!model)	/* before the first thread: nothing to schedule */
		return syscall(SYS_sched_yield);
	TRUST_SITE();
	trust_sleep_point("sched_yield (repeated)");
	/* fuzzing: a long run of yields with no atomic write while no other
	 * thread can run is a livelock (check_lone_spin) */
	if (!trust) {
		Thread *th = thread_current();
		ModelExecution *ex = model->get_execution();
		unsigned int w = ex->thread_writes(th->get_id());
		if (w != th->yield_writes || ex->others_can_run(th->get_id()))
			th->yield_writes = w;
		ex->check_lone_spin(th->yield_writes, "sched_yield loop");
	}
	model->switch_thread(new ModelAction(THREAD_YIELD, std::memory_order_seq_cst, thread_current(), VALUE_NONE));
	return 0;
}

void pthread_exit(void *value_ptr) {
	Thread * th = thread_current();
	th->set_pthread_return(value_ptr);
#ifdef TLS
	/* Exit the real thread: its TLS destructor finishes the model thread
	 * exactly as a normal return from the start routine does.  Not for
	 * main: the model runs on the program's initial thread, which must not
	 * exit; main finishes as a model thread (below) and the other threads
	 * run on, as POSIX says.  The execution ends when they have all
	 * finished, and the context of main is never resumed. */
	if (th != model->getInitThread())
		real_pthread_exit(NULL);
#endif
	if (th != model->getInitThread())
		trust_thread_done();
	model->switch_thread(new ModelAction(THREADONLY_FINISH, std::memory_order_seq_cst, th));
	//Need to exit so we don't return to the program
	real_pthread_exit(NULL);
}

/** The model's mutex for p_mutex.  init: pthread_mutex_init (else first
 *  use of a statically initialized mutex). */
static int mutex_init(pthread_mutex_t *p_mutex, const pthread_mutexattr_t *attr, bool init) {
	createModelIfNotExist();
	int mutex_type = PTHREAD_MUTEX_DEFAULT;
	if (attr != NULL)
		pthread_mutexattr_gettype(attr, &mutex_type);

	cdsc::snapmutex *m = new cdsc::snapmutex(mutex_type);
	if (trust)
		m->set_word_location(p_mutex, init);

	ModelExecution *execution = model->get_execution();
	execution->getMutexMap()->put(p_mutex, m);

	return 0;
}

int pthread_mutex_init(pthread_mutex_t *p_mutex, const pthread_mutexattr_t *attr) {
	return mutex_init(p_mutex, attr, true);
}

/** An ERRORCHECK mutex that the calling thread already holds: locking it
 *  again fails with EDEADLK instead of blocking. */
static bool mutex_relock_error(cdsc::snapmutex *m)
{
	struct cdsc::mutex_state *st = m->get_state();
	return st->type == PTHREAD_MUTEX_ERRORCHECK && st->locked == thread_current();
}

int pthread_mutex_lock(pthread_mutex_t *p_mutex) {
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();

	/* to protect the case where PTHREAD_MUTEX_INITIALIZER is used
	   instead of pthread_mutex_init, or where *p_mutex is not stored
	   in the execution->mutex_map for some reason. */
	if (!execution->getMutexMap()->contains(p_mutex)) {
		mutex_init(p_mutex, NULL, false);
	}

	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	if (m != NULL) {
		if (mutex_relock_error(m))
			return EDEADLK;
		m->lock();
	} else {
		return 1;
	}

	return 0;
}

int pthread_mutex_trylock(pthread_mutex_t *p_mutex) {
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();
	/* a statically initialized mutex whose first operation is trylock */
	if (!execution->getMutexMap()->contains(p_mutex))
		mutex_init(p_mutex, NULL, false);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);
	return m->try_lock() ? 0 : EBUSY;
}
int pthread_mutex_unlock(pthread_mutex_t *p_mutex) {
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	if (m != NULL) {
		/* ERRORCHECK and RECURSIVE mutexes check the owner (POSIX) */
		struct cdsc::mutex_state *st = m->get_state();
		if ((st->type == PTHREAD_MUTEX_ERRORCHECK || st->type == PTHREAD_MUTEX_RECURSIVE) &&
				st->locked != thread_current())
			return EPERM;
		m->unlock();
	} else {
		printf("try to unlock an untracked pthread_mutex\n");
		return 1;
	}

	return 0;
}

/* The model's mutex lives in its own table; glibc's destroy would read
 * the (possibly reused) memory and fail with EBUSY. */
int pthread_mutex_destroy(pthread_mutex_t *p_mutex) {
	return 0;
}

/* Timed locks: in fuzzing mode the thread retries (pausing, see
 * model_retry_pause) until the deadline passes on the virtual clock.  In -g, time is abstract: where the
 * lock would block it times out, unless the timeout repeats the thread's
 * previous one with no write in between (trust.h); then it blocks as
 * pthread_mutex_lock does. */
static int mutex_timedlock(pthread_mutex_t *p_mutex, clockid_t clk,
		const struct timespec *abstime, const char *pos)
{
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();
	if (!execution->getMutexMap()->contains(p_mutex))
		mutex_init(p_mutex, NULL, false);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);
	struct cdsc::mutex_state *st = m->get_state();
	if (mutex_relock_error(m))
		return EDEADLK;
	if (st->type == PTHREAD_MUTEX_RECURSIVE && st->locked == thread_current()) {
		m->lock();
		return 0;
	}
	uint64_t deadline = monotonic_deadline(clk, abstime);
	TrustMark mark = trust ? trust_timeout_mark() : TrustMark();
	while (!m->try_lock()) {
		if (trust) {
			trust_timeout(p_mutex, mark, pos);
			trust->timePasses(thread_current_id(), deadline);
			return ETIMEDOUT;
		}
		if (monotonic_now() >= deadline)
			return ETIMEDOUT;
		model_retry_pause(deadline);
	}
	return 0;
}

int pthread_mutex_timedlock(pthread_mutex_t *__restrict p_mutex,
		const struct timespec *__restrict abstime) {
	TRUST_SITE();
	return mutex_timedlock(p_mutex, CLOCK_REALTIME, abstime, "pthread_mutex_timedlock");
}

int pthread_mutex_clocklock(pthread_mutex_t *__restrict p_mutex, clockid_t clk,
		const struct timespec *__restrict abstime) {
	TRUST_SITE();
	return mutex_timedlock(p_mutex, clk, abstime, "pthread_mutex_clocklock");
}

pthread_t pthread_self() {
	createModelIfNotExist();
	Thread* th = model->get_current_thread();
	return (pthread_t)th->get_id();
}

/* Waiting for a word of a primitive (rwlock, barrier, once) that is not
 * a mutex: -g blocks the thread (a later write of the word revisits the
 * read); fuzzing waits as on a futex while the word holds 'seen' (the
 * model's futex: a wake cannot fall between the check and the wait), so
 * a thread that waits forever is blocked and a deadlock is reported. */
static void prim_wait(uint32_t *w, uint32_t seen, const char *pos)
{
	if (trust)
		cds_assume(0, pos);
	syscall(SYS_futex, w, FUTEX_WAIT_PRIVATE, seen, NULL, NULL, 0);
}

/** Fuzzing: wake the waiters of w (after a write that may end a wait). */
static void prim_wake(uint32_t *w)
{
	if (!trust)
		syscall(SYS_futex, w, FUTEX_WAKE_PRIVATE, INT_MAX, NULL, NULL, 0);
}

/* Barriers, as GenMC models them (without its BAM optimization): the
 * first word counts arrivals, the second holds the barrier's size.  A
 * waiter increments the arrivals and waits until they reach the end of
 * its round.  In -g mode the waiting read blocks the thread unless it
 * reads such a value (later writes revisit it); in fuzzing mode the
 * thread waits on the word (prim_wait), and the last arrival wakes it. */
struct cds_barrier {
	uint32_t arrived;
	uint32_t count;
};

int pthread_barrier_init(pthread_barrier_t *b, const pthread_barrierattr_t *attr,
												 unsigned int count) {
	createModelIfNotExist();
	if (count == 0)
		return EINVAL;
	cds_barrier *cb = (cds_barrier *)b;
	cds_atomic_store32(&cb->count, count, 0, "pthread_barrier_init");
	cds_atomic_store32(&cb->arrived, 0, 0, "pthread_barrier_init");
	return 0;
}

int pthread_barrier_wait(pthread_barrier_t *b) {
	cds_barrier *cb = (cds_barrier *)b;
	uint32_t size = cds_atomic_load32(&cb->count, 0, "pthread_barrier_wait");
	if (size == 0) {
		model->assert_user_bug("pthread_barrier_wait() on an uninitialized barrier");
		return EINVAL;
	}
	uint32_t old = cds_atomic_fetch_add32(&cb->arrived, 1, 4, "pthread_barrier_wait");
	if ((old + 1) % size == 0)
		prim_wake(&cb->arrived);	/* the round is complete */
	while (true) {
		cds_block_region(BLOCK_PRIM);
		uint32_t now = cds_atomic_load32(&cb->arrived, 2, "pthread_barrier_wait");
		if (old / size < now / size)
			break;
		prim_wait(&cb->arrived, now, "pthread_barrier_wait");
	}
	return (old % size != 0) ? 0 : PTHREAD_BARRIER_SERIAL_THREAD;
}

int pthread_barrier_destroy(pthread_barrier_t *b) {
	cds_barrier *cb = (cds_barrier *)b;
	cds_atomic_store32(&cb->count, 0, 0, "pthread_barrier_destroy");
	return 0;
}

/* Read-write locks, in the style of GenMC's: a lock word per thread.
 * The lock words are the first 12 32-bit words of the pthread_rwlock_t
 * (bytes 0..47), which every glibc static initializer zeroes
 * (PTHREAD_RWLOCK_INITIALIZER and the _NP kinds); the rest, glibc's
 * __flags (the kind: PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP
 * stores 2 at byte 48) and padding, is left alone.  Using it as a lock
 * word made that initializer look like two read locks, so the first
 * wrlock waited forever.  Word i (1..11) belongs to the thread whose
 * number is i;
 * word 0 is shared by every other thread.  A thread's number is its
 * canonical id in -g mode, which is the same in every replay, and its
 * runtime id when fuzzing; a runtime id would differ between -g replays
 * (it follows creation order, which revisits change).
 *  - A reader takes its own word: a word holds the number of read locks
 *    its threads hold, or RWLOCK_WRITER / RWLOCK_HELD.  On a word of its
 *    own, an acquire CAS 0 -> 1 that reads n > 0 finds the thread's own
 *    read locks (no one else writes the word while n > 0), and the thread
 *    stores n + 1: read locks nest, as POSIX allows.  On the shared word, a
 *    reader reads the count and CASes it to one more, retrying a CAS that
 *    lost a race with another reader, so any number of readers share the
 *    lock.
 *  - A writer takes every word in order (1..11, 0) with an acquire CAS
 *    0 -> WRITER, then marks the first one HELD: the lock is held from
 *    that store on (while it waits for readers, it marks it WAITING).  While it waits it holds the words it took, so a reader
 *    whose word it holds waits as well (writer preference, as in GenMC,
 *    which POSIX allows; glibc prefers readers by default).  A thread's
 *    nested read locks never wait.
 *  - Unlock is a release RMW of the thread's own word: one read lock
 *    fewer, or for a writer (WRITER or HELD) WRITER; a writer then turns
 *    the first word from HELD to WRITER (the lock is no longer held) and
 *    releases every word in reverse order, the first word last, so that a
 *    writer waiting for the first word finds every other word free.
 *  - Try-locks must not fail while no thread holds the lock (POSIX: they
 *    fail only where the blocking call would block).  The first word tells
 *    a writer's state: WRITER while it takes or releases words, WAITING+i
 *    while it waits for the readers of word i, HELD once it holds it.  A try-lock
 *    fails on a reader count, HELD, or WAITING while the word the writer
 *    waits on has readers (the mark, WAITING + that word's index, stays
 *    until the writer wakes up); a word marked WRITER is
 *    transient (a writer taking words, or releasing them: it needs
 *    nothing of ours), so the try-lock waits for it as the blocking call
 *    does.  Before, two try-writers could both fail on each other's first
 *    word, and a try-lock failed on a word of a writer that was releasing
 *    it, while no thread held the lock.
 * Where it must wait, a thread blocks in -g mode (assume): a later write of
 * the word revisits the read.  In fuzzing mode it waits on the word as on
 * a futex (sysfutex.cc), and every write that may end a wait wakes the
 * word's waiters: so a deadlock blocks every thread and is reported, where
 * a yield-and-retry loop never ended. */
/* Every kind (pthread_rwlockattr_setkind_np, the _NP initializers) gets
 * the same lock: writer preference with read locks that nest without
 * waiting, which each kind allows (a nested read lock under
 * PREFER_WRITER_NONRECURSIVE may deadlock in glibc; here it never does).
 * Attributes are accepted and ignored (pthread_rwlock_init). */
#define RWLOCK_WORDS 12
#define RWLOCK_WRITER 0xffffffffu
#define RWLOCK_HELD 0xfffffffeu
#define RWLOCK_WAITING 0xfffffff0u	/* + the word a writer waits on */
#define RW_ACQ 2
#define RW_REL 3
#define RW_ACQREL 4
/* word 0, shared by the threads without a word of their own: a reader
 * count, plus RW0_X while a writer has it */
#define RW0_X 0x80000000u
#define RW0_COUNT 0x7fffffffu
static uint32_t *rwlock_word(pthread_rwlock_t *rw, int i)
{
	static_assert(sizeof(pthread_rwlock_t) >= RWLOCK_WORDS * sizeof(uint32_t),
								"pthread_rwlock_t too small");
	return (uint32_t *)rw + i;
}

/** The index of the calling thread's word (0: the shared one). */
static int rwlock_self()
{
	int n = trust ? trust->canonicalId(thread_current_id()) : id_to_int(thread_current_id());
	return (n >= 1 && n < RWLOCK_WORDS) ? n : 0;
}

/** Lock order of the writer: words 1..RWLOCK_WORDS-1, then 0. */
static int rwlock_nth(int k)
{
	return (k + 1) % RWLOCK_WORDS;
}

static bool rwlock_cas(uint32_t *w, uint32_t expected, uint32_t v, const char *pos)
{
	return cds_atomic_compare_exchange32_v1(w, expected, v, RW_ACQ, RW_ACQ, pos) == expected;
}

/** Store v to a lock word.  Fuzzing: as an exchange, so that every write
 *  of a lock word is an RMW: the writes are then totally ordered and an
 *  RMW reads the latest (rwlock_first_busy's probe).  A plain store let a
 *  later RMW read an older value and be ordered before the store, which
 *  also put that stale value in memory: a futex-style wait (prim_wait)
 *  then waited on a count no thread would change. */
static void rwlock_store(uint32_t *w, uint32_t v, int mo, const char *pos)
{
	if (trust) {
		cds_atomic_store32(w, v, mo, pos);
		return;
	}
	model_rmwr_sized_action_helper(w, mo, sizeof(*w), pos);
	model_rmw_action_helper(w, v, mo, pos);
	*w = v;
}

/** Load a lock word.  Fuzzing: an RMW (adding 0), which reads the latest
 *  value (rwlock_store), where a load could find readers long gone. */
static uint32_t rwlock_load(uint32_t *w, const char *pos)
{
	return trust ? cds_atomic_load32(w, RW_ACQ, pos) : cds_atomic_fetch_add32(w, 0, RW_ACQ, pos);
}

/** An RMW of word 0: op 'a' adds v, 'o' ors it in, 'n' ands it.
 *  Returns the old value. */
static uint32_t rw0_rmw(uint32_t *w, char op, uint32_t v, int mo, const char *pos)
{
	uint32_t old = (uint32_t)model_rmwr_sized_action_helper(w, mo, sizeof(*w), pos);
	uint32_t nv = op == 'a' ? old + v : op == 'o' ? (old | v) : (old & v);
	model_rmw_action_helper(w, nv, mo, pos);
	*w = nv;
	return old;
}

/** Do the readers of word i (value v) hold the lock? */
static bool rwlock_has_readers(int i, uint32_t v)
{
	if (i == 0)
		return (v & RW0_COUNT) != 0;
	return v != 0 && v < RWLOCK_WAITING;
}

static void rwlock_release(pthread_rwlock_t *rw, int i, const char *pos)
{
	uint32_t *w = rwlock_word(rw, i);
	if (i == 0)	/* keep the counts of readers backing off */
		rw0_rmw(w, 'n', ~RW0_X, RW_REL, pos);
	else
		rwlock_store(w, 0, RW_REL, pos);
	prim_wake(w);
}

/** The first word holds first: EBUSY if the lock is held (HELD, or a
 *  writer waits for the readers of a word that still has readers), else 0
 *  (transient: wait for the word). */
static int rwlock_first_busy(pthread_rwlock_t *rw, uint32_t first, const char *pos)
{
	if (first == RWLOCK_HELD)
		return EBUSY;
	if (first != 0 && first < RWLOCK_WAITING)
		return EBUSY;	/* readers of the first word hold it */
	if (first < RWLOCK_WAITING || first >= RWLOCK_WAITING + RWLOCK_WORDS)
		return 0;
	/* the mark stays until the writer wakes up: look at the word */
	int i = first - RWLOCK_WAITING;
	uint32_t v = rwlock_load(rwlock_word(rw, i), pos);
	return rwlock_has_readers(i, v) ? EBUSY : 0;
}

/** A try-lock found a word other than the first with value seen, not 0.
 *  EBUSY if the lock is held: by readers (a reader count), or as the
 *  first word says; else 0: a writer is taking or releasing words. */
static int rwlock_busy(pthread_rwlock_t *rw, uint32_t seen, const char *pos)
{
	if (seen < RWLOCK_WAITING)
		return EBUSY;
	uint32_t v = rwlock_load(rwlock_word(rw, rwlock_nth(0)), pos);
	return rwlock_first_busy(rw, v, pos);
}

/** One attempt to take a read lock.  0 on success, EBUSY if a writer holds
 *  the lock (or waits for readers), EAGAIN if the thread holds too many
 *  read locks.  With 'blocking', a word taken by a writer is waited for;
 *  otherwise only a transient one is. */
static int rwlock_rd(pthread_rwlock_t *rw, bool blocking, const char *pos)
{
	int self = rwlock_self();
	uint32_t *w = rwlock_word(rw, self);
	while (true) {
		cds_block_region(BLOCK_PRIM);
		uint32_t old;
		if (self != 0) {
			old = cds_atomic_compare_exchange32_v1(w, 0, 1, RW_ACQ, RW_ACQ, pos);
			if (old == 0)
				return 0;
		} else {
			/* the shared word: an increment, which never fails (a
			 * CAS retried after losing to another reader multiplied
			 * the executions); backed off if a writer has the word */
			old = rw0_rmw(w, 'a', 1, RW_ACQ, pos);
			if (!(old & RW0_X)) {
				if ((old & RW0_COUNT) + 1 == RW0_COUNT) {
					rw0_rmw(w, 'a', (uint32_t)-1, RW_REL, pos);
					return EAGAIN;
				}
				return 0;
			}
			old = rw0_rmw(w, 'a', (uint32_t)-1, RW_REL, pos) - 1;
			prim_wake(w);	/* the writer may wait for the count */
			if (!(old & RW0_X))
				continue;	/* the writer left meanwhile */
			if (!blocking) {
				uint32_t f = rwlock_load(rwlock_word(rw, rwlock_nth(0)), pos);
				int r = rwlock_first_busy(rw, f, pos);
				if (r)
					return r;
			}
			prim_wait(w, old, pos);
			continue;
		}
		if (old < RWLOCK_WAITING) {
			/* nested: the word is ours */
			if (old + 1 == RWLOCK_WAITING)
				return EAGAIN;
			rwlock_store(w, old + 1, 0, pos);
			return 0;
		}
		if (!blocking) {
			int r = self == rwlock_nth(0) ? rwlock_first_busy(rw, old, pos) :
				rwlock_busy(rw, old, pos);
			if (r)
				return r;
		}
		prim_wait(w, old, pos);
	}
}

/** Take the write lock: 0, or (not blocking) EBUSY with nothing taken. */
static int rwlock_wr(pthread_rwlock_t *rw, bool blocking, const char *pos)
{
	uint32_t *first = rwlock_word(rw, rwlock_nth(0));
	int marked = -1;
	for (int k = 0;k < RWLOCK_WORDS;k++) {
		uint32_t *w = rwlock_word(rw, rwlock_nth(k));
		if (rwlock_nth(k) == 0) {
			/* the shared word, last: only the writer that holds the
			 * others gets here.  Claim it, then wait for its readers */
			cds_block_region(BLOCK_PRIM);
			uint32_t old = rw0_rmw(w, 'o', RW0_X, RW_ACQ, pos);
			while (old & RW0_COUNT) {
				if (!blocking) {
					rwlock_release(rw, 0, pos);
					while (k-- > 0)
						rwlock_release(rw, rwlock_nth(k), pos);
					return EBUSY;
				}
				if (marked != k) {
					rwlock_store(first, RWLOCK_WAITING, 0, pos);
					prim_wake(first);
					marked = k;
				}
				prim_wait(w, old, pos);
				cds_block_region(BLOCK_PRIM);
				old = rwlock_load(w, pos);
			}
			continue;
		}
		while (true) {
			cds_block_region(BLOCK_PRIM);
			uint32_t old = cds_atomic_compare_exchange32_v1(w, 0, RWLOCK_WRITER, RW_ACQ, RW_ACQ, pos);
			if (old == 0)
				break;
			/* At the first word, a writer holds the lock (HELD), waits
			 * for readers (WAITING), or is taking or releasing words
			 * (WRITER: transient).  At a later word (we hold the first):
			 * readers hold it, or (WRITER) a writer releasing its words,
			 * which needs nothing of ours (transient). */
			bool busy = old != RWLOCK_WRITER;
			if (!blocking && (k == 0 ? rwlock_first_busy(rw, old, pos) : busy)) {
				while (k-- > 0)
					rwlock_release(rw, rwlock_nth(k), pos);
				return EBUSY;
			}
			if (busy && k > 0 && marked != k) {
				/* waiting for the readers of this word: try-locks
				 * fail while it has readers, rather than wait */
				rwlock_store(first, RWLOCK_WAITING + rwlock_nth(k), 0, pos);
				prim_wake(first);
				marked = k;
			}
			prim_wait(w, old, pos);
		}
	}
	/* held from here on; try-locks waiting on the first word see it */
	rwlock_store(first, RWLOCK_HELD, 0, pos);
	prim_wake(first);
	return 0;
}

int pthread_rwlock_init(pthread_rwlock_t *rw, const pthread_rwlockattr_t *attr) {
	createModelIfNotExist();
	/* as for mutex words: the next atomic access of each word takes the
	 * current value, 0, as its initial store */
	memset(rw, 0, RWLOCK_WORDS * sizeof(uint32_t));
	resetShadow(rw, RWLOCK_WORDS * sizeof(uint32_t));
	return 0;
}

int pthread_rwlock_destroy(pthread_rwlock_t *rw) {
	return 0;
}

int pthread_rwlock_rdlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_rd(rw, true, "pthread_rwlock_rdlock");
}

int pthread_rwlock_tryrdlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_rd(rw, false, "pthread_rwlock_tryrdlock");
}

int pthread_rwlock_wrlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_wr(rw, true, "pthread_rwlock_wrlock");
}

int pthread_rwlock_trywrlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_wr(rw, false, "pthread_rwlock_trywrlock");
}

int pthread_rwlock_unlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	const char *pos = "pthread_rwlock_unlock";
	int self = rwlock_self();
	uint32_t *w = rwlock_word(rw, self);
	uint32_t *first = rwlock_word(rw, rwlock_nth(0));
	if (self == 0) {
		/* the shared word: a writer has the first word HELD (no reader
		 * holds the lock then) */
		bool writer = cds_atomic_load32(first, RW_ACQ, pos) == RWLOCK_HELD;
		if (!writer) {
			uint32_t old = rw0_rmw(w, 'a', (uint32_t)-1, RW_REL, pos);
			if ((old & RW0_COUNT) == 0) {
				rw0_rmw(w, 'a', 1, RW_REL, pos);
				model->assert_user_bug("pthread_rwlock_unlock() of a read-write lock the thread does not hold");
				return EPERM;
			}
			prim_wake(w);
			return 0;
		}
		rwlock_store(first, RWLOCK_WRITER, 0, pos);
		prim_wake(first);
		for (int k = RWLOCK_WORDS - 1;k >= 0;k--)
			rwlock_release(rw, rwlock_nth(k), pos);
		return 0;
	}
	uint32_t old = model_rmwr_sized_action_helper(w, RW_REL, sizeof(*w), pos);
	if (old == 0) {
		model_rmwc_action_helper(w, RW_REL, pos);
		model->assert_user_bug("pthread_rwlock_unlock() of a read-write lock the thread does not hold");
		return EPERM;
	}
	bool writer = old >= RWLOCK_WAITING;
	/* a writer: the lock stops being held (HELD -> WRITER: a releasing
	 * writer's words are transient to try-locks) before any word is free */
	uint32_t nv = writer ? RWLOCK_WRITER : old - 1;
	model_rmw_action_helper(w, nv, RW_REL, pos);
	*w = nv;
	if (!writer) {
		if (nv == 0)
			prim_wake(w);
		return 0;
	}
	if (w != first) {
		rwlock_store(first, RWLOCK_WRITER, 0, pos);
		prim_wake(first);
	}
	for (int k = RWLOCK_WORDS - 1;k >= 0;k--)
		rwlock_release(rw, rwlock_nth(k), pos);
	return 0;
}

int pthread_key_delete(pthread_key_t) {
	model_print("key_delete is called\n");
	return 0;
}

/** The model's condition variable for p_cond (see mutex_init). */
static int cond_init(pthread_cond_t *p_cond, const pthread_condattr_t *attr, bool init) {
	createModelIfNotExist();
	cdsc::snapcondition_variable *v = new cdsc::snapcondition_variable();
	if (trust)
		v->set_word_location(p_cond, init);

	ModelExecution *execution = model->get_execution();
	execution->getCondMap()->put(p_cond, v);
	return 0;
}

int pthread_cond_init(pthread_cond_t *p_cond, const pthread_condattr_t *attr) {
	return cond_init(p_cond, attr, true);
}

int pthread_cond_wait(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex) {
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		cond_init(p_cond, NULL, false);
	if ( !execution->getMutexMap()->contains(p_mutex) )
		mutex_init(p_mutex, NULL, false);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	v->wait(*m);
	return 0;
}

static int cond_timedwait_mono(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex,
		uint64_t time);

/* Timed read-write lock operations: in fuzzing mode the thread retries
 * (pausing) until the deadline passes on the virtual clock.  In -g, time is
 * abstract: where the lock would block it times out, unless the timeout
 * repeats the thread's previous one with no write in between (trust.h);
 * then it blocks as the untimed operation does. */
static int rwlock_timed(pthread_rwlock_t *rw, bool wr, clockid_t clk,
		const struct timespec *abstime, const char *pos)
{
	createModelIfNotExist();
	uint64_t deadline = monotonic_deadline(clk, abstime);
	TrustMark mark = trust ? trust_timeout_mark() : TrustMark();
	while (true) {
		int r = wr ? rwlock_wr(rw, false, pos) : rwlock_rd(rw, false, pos);
		if (r != EBUSY)
			return r;
		if (trust) {
			trust_timeout(rw, mark, pos);
			trust->timePasses(thread_current_id(), deadline);
			return ETIMEDOUT;
		}
		if (monotonic_now() >= deadline)
			return ETIMEDOUT;
		model_retry_pause(deadline);
	}
}

int pthread_rwlock_timedrdlock(pthread_rwlock_t *rw, const struct timespec *abstime) {
	TRUST_SITE();
	return rwlock_timed(rw, false, CLOCK_REALTIME, abstime, "pthread_rwlock_timedrdlock");
}

int pthread_rwlock_timedwrlock(pthread_rwlock_t *rw, const struct timespec *abstime) {
	TRUST_SITE();
	return rwlock_timed(rw, true, CLOCK_REALTIME, abstime, "pthread_rwlock_timedwrlock");
}

int pthread_rwlock_clockrdlock(pthread_rwlock_t *rw, clockid_t clk, const struct timespec *abstime) {
	TRUST_SITE();
	return rwlock_timed(rw, false, clk, abstime, "pthread_rwlock_clockrdlock");
}

int pthread_rwlock_clockwrlock(pthread_rwlock_t *rw, clockid_t clk, const struct timespec *abstime) {
	TRUST_SITE();
	return rwlock_timed(rw, true, clk, abstime, "pthread_rwlock_clockwrlock");
}

int pthread_cond_timedwait(pthread_cond_t *p_cond,
													 pthread_mutex_t *p_mutex, const struct timespec *abstime) {
	createModelIfNotExist();	/* before the clock is read */
	TRUST_SITE();
	/* our condition variables ignore pthread_condattr_setclock */
	return cond_timedwait_mono(p_cond, p_mutex,
		monotonic_deadline(CLOCK_REALTIME, abstime));
}

/* glibc 2.30+: libstdc++ uses it for condition_variable waits on
 * steady_clock (wait_for, wait_until) */
int pthread_cond_clockwait(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex,
		clockid_t clk, const struct timespec *abstime) {
	createModelIfNotExist();
	TRUST_SITE();
	return cond_timedwait_mono(p_cond, p_mutex, monotonic_deadline(clk, abstime));
}

static int cond_timedwait_mono(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex,
		uint64_t time) {
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		cond_init(p_cond, NULL, false);
	if ( !execution->getMutexMap()->contains(p_mutex) )
		mutex_init(p_mutex, NULL, false);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	if (trust) {
		if (!v->trust_timed_wait(*m))
			return 0;
		trust->timePasses(thread_current_id(), time);
		return ETIMEDOUT;
	}

	ModelAction * timed_wait = new ModelAction(ATOMIC_TIMEDWAIT, std::memory_order_seq_cst, v, (uint64_t) m);
	timed_wait->set_time(time);
	if (model->switch_thread(timed_wait) == ETIMEDOUT) {
		/* POSIX: the mutex is held again on return, also after a timeout.
		 * A timeout decided before the wait began left it held. */
		if (m->get_state()->locked != thread_current())
			m->lock();
		return ETIMEDOUT;
	}
	m->lock();
	return 0;
}

int pthread_cond_signal(pthread_cond_t *p_cond) {
	createModelIfNotExist();
	// notify only one blocked thread
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		cond_init(p_cond, NULL, false);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);

	v->notify_one();
	return 0;
}

int pthread_cond_broadcast(pthread_cond_t *p_cond) {
	createModelIfNotExist();
	// notify all blocked threads
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		cond_init(p_cond, NULL, false);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);

	v->notify_all();
	return 0;
}

int pthread_cond_destroy(pthread_cond_t *p_cond) {
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();

	if (execution->getCondMap()->contains(p_cond)) {
		cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);
		delete v;
		execution->getCondMap()->remove(p_cond);
	}
	return 0;
}

/* pthread_getattr_np: see sysfutex.cc */
/* pthread_setname_np: see sysfutex.cc */

/* pthread_once: a model-visible state machine on the once word (0: not
 * run, 1: running, 2: done), so the initializer's writes happen before
 * every caller's return, as in glibc (acquire/release).  Without it the
 * program's calls went to libc, invisible to the model: callers raced on
 * data the initializer wrote. */
/* C++ function-local statics (Itanium ABI guards).  The program's
 * inlined fast path is an acquire load of the guard's first byte, which
 * CDSPass instruments; libstdc++'s (or libc++abi's) __cxa_guard_* do the
 * rest with uninstrumented atomics and futexes, so the model saw neither
 * the release of the initialisation nor the wait, and every reader of a
 * lazily initialised static raced with its initialiser.  Modelled like
 * pthread_once: byte 0 is "done", byte 1 "in progress". */
typedef long long guard_t;	/* as the compiler declares it */
typedef int (*guard_acq_t)(guard_t *);
typedef void (*guard_rel_t)(guard_t *);

/* file scope, not function-local statics: those would call the guard
 * functions themselves */
static guard_acq_t real_guard_acquire;
static guard_rel_t real_guard_release, real_guard_abort;

static bool guard_native()
{
	return !model || GET_MODEL_FLAG || thread_current() == NULL;
}

extern "C" int __cxa_guard_acquire(guard_t *g)
{
	if (guard_native()) {
		if (!real_guard_acquire)
			real_guard_acquire = (guard_acq_t)dlsym(RTLD_NEXT, "__cxa_guard_acquire");
		return real_guard_acquire(g);
	}
	/* byte 0: the program's fast path ("done" when nonzero); byte 1 holds
	 * the whole state (0 none, 1 in progress, 2 done), so a thread that
	 * read byte 0 stale cannot start a second initialisation */
	uint8_t *b = (uint8_t *)g;
	if (cds_atomic_load8(b, 2, "__cxa_guard_acquire") != 0)
		return 0;
	for (;;) {
		uint8_t v = cds_atomic_compare_exchange8_v1(b + 1, 0, 1, 4, 2, "__cxa_guard_acquire");
		if (v == 0)
			return 1;
		while (v == 1) {
			cds_block_region(BLOCK_PRIM);
			v = cds_atomic_load8(b + 1, 2, "__cxa_guard_acquire");
			if (v == 1) {
				if (trust)
					cds_assume(0, "__cxa_guard_acquire");
				sched_yield();
			}
		}
		if (v == 2)
			return 0;
		/* 0: the initialiser threw (__cxa_guard_abort): try again */
	}
}

extern "C" void __cxa_guard_release(guard_t *g) noexcept
{
	if (guard_native()) {
		if (!real_guard_release)
			real_guard_release = (guard_rel_t)dlsym(RTLD_NEXT, "__cxa_guard_release");
		real_guard_release(g);
		return;
	}
	uint8_t *b = (uint8_t *)g;
	cds_atomic_store8(b + 1, 2, 3, "__cxa_guard_release");
	cds_atomic_store8(b, 1, 3, "__cxa_guard_release");
}

extern "C" void __cxa_guard_abort(guard_t *g) noexcept
{
	if (guard_native()) {
		if (!real_guard_abort)
			real_guard_abort = (guard_rel_t)dlsym(RTLD_NEXT, "__cxa_guard_abort");
		real_guard_abort(g);
		return;
	}
	cds_atomic_store8((uint8_t *)g + 1, 0, 3, "__cxa_guard_abort");
}

int pthread_once(pthread_once_t *once, void (*init)(void)) {
	if (!model || GET_MODEL_FLAG || thread_current() == NULL) {
		typedef int (*once_t)(pthread_once_t *, void (*)(void));
		static once_t real_once = NULL;
		if (real_once == NULL)
			real_once = (once_t)dlsym(RTLD_NEXT, "pthread_once");
		return real_once(once, init);
	}
	uint32_t *w = (uint32_t *)once;
	if (cds_atomic_load32(w, 2, "pthread_once") == 2)
		return 0;
	if (cds_atomic_compare_exchange32_v1(w, 0, 1, 4, 2, "pthread_once") == 0) {
		init();
		cds_atomic_store32(w, 2, 3, "pthread_once");
		prim_wake(w);
		return 0;
	}
	uint32_t v;
	while (cds_block_region(BLOCK_PRIM), (v = cds_atomic_load32(w, 2, "pthread_once")) != 2)
		prim_wait(w, v, "pthread_once");
	return 0;
}
