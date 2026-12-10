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

/* The model compares timed-wait deadlines with CLOCK_MONOTONIC; convert a
 * deadline on another clock (CLOCK_REALTIME by default for condition
 * variables) by its distance from that clock's present. */
static uint64_t monotonic_deadline(clockid_t clk, const struct timespec *abstime)
{
	int64_t t = (int64_t)abstime->tv_sec * 1000000000 + abstime->tv_nsec;
	if (clk == CLOCK_MONOTONIC)
		return t;
	struct timespec now, mono;
	clock_gettime(clk, &now);
	clock_gettime(CLOCK_MONOTONIC, &mono);
	int64_t d = t - ((int64_t)now.tv_sec * 1000000000 + now.tv_nsec);
	int64_t m = (int64_t)mono.tv_sec * 1000000000 + mono.tv_nsec;
	return (uint64_t)(m + d < 0 ? 0 : m + d);
}

static uint64_t monotonic_now()
{
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return (uint64_t)t.tv_sec * 1000000000 + t.tv_nsec;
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

int pthread_mutex_init(pthread_mutex_t *p_mutex, const pthread_mutexattr_t * attr) {
	createModelIfNotExist();
	int mutex_type = PTHREAD_MUTEX_DEFAULT;
	if (attr != NULL)
		pthread_mutexattr_gettype(attr, &mutex_type);

	cdsc::snapmutex *m = new cdsc::snapmutex(mutex_type);
	if (trust)
		m->set_word_location(p_mutex);

	ModelExecution *execution = model->get_execution();
	execution->getMutexMap()->put(p_mutex, m);

	return 0;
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
		pthread_mutex_init(p_mutex, NULL);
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
		pthread_mutex_init(p_mutex, NULL);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);
	return m->try_lock() ? 0 : EBUSY;
}
int pthread_mutex_unlock(pthread_mutex_t *p_mutex) {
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

/* Timed locks: in fuzzing mode the thread retries (yielding) until the
 * deadline passes on the real clock.  In -g, time is abstract: where the
 * lock would block it times out, unless the timeout repeats the thread's
 * previous one with no write in between (trust.h); then it blocks as
 * pthread_mutex_lock does. */
static int mutex_timedlock(pthread_mutex_t *p_mutex, clockid_t clk,
		const struct timespec *abstime, const char *pos)
{
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();
	if (!execution->getMutexMap()->contains(p_mutex))
		pthread_mutex_init(p_mutex, NULL);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);
	struct cdsc::mutex_state *st = m->get_state();
	if (mutex_relock_error(m))
		return EDEADLK;
	if (st->type == PTHREAD_MUTEX_RECURSIVE && st->locked == thread_current()) {
		m->lock();
		return 0;
	}
	uint64_t deadline = monotonic_deadline(clk, abstime);
	int mark = trust ? trust_timeout_mark() : 0;
	while (!m->try_lock()) {
		if (trust) {
			trust_timeout(p_mutex, mark, pos);
			return ETIMEDOUT;
		}
		if (monotonic_now() >= deadline)
			return ETIMEDOUT;
		sched_yield();
	}
	return 0;
}

int pthread_mutex_timedlock(pthread_mutex_t *__restrict p_mutex,
		const struct timespec *__restrict abstime) {
	return mutex_timedlock(p_mutex, CLOCK_REALTIME, abstime, "pthread_mutex_timedlock");
}

int pthread_mutex_clocklock(pthread_mutex_t *__restrict p_mutex, clockid_t clk,
		const struct timespec *__restrict abstime) {
	return mutex_timedlock(p_mutex, clk, abstime, "pthread_mutex_clocklock");
}

pthread_t pthread_self() {
	createModelIfNotExist();
	Thread* th = model->get_current_thread();
	return (pthread_t)th->get_id();
}

/* Barriers, as GenMC models them (without its BAM optimization): the
 * first word counts arrivals, the second holds the barrier's size.  A
 * waiter increments the arrivals and waits until they reach the end of
 * its round.  In -g mode the waiting read blocks the thread unless it
 * reads such a value (later writes revisit it); in fuzzing mode the
 * thread yields and reads again. */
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
	while (true) {
		cds_block_region(BLOCK_PRIM);
		uint32_t now = cds_atomic_load32(&cb->arrived, 2, "pthread_barrier_wait");
		if (old / size < now / size)
			break;
		if (trust)
			cds_assume(0, "pthread_barrier_wait");
		sched_yield();
	}
	return (old % size != 0) ? 0 : PTHREAD_BARRIER_SERIAL_THREAD;
}

int pthread_barrier_destroy(pthread_barrier_t *b) {
	cds_barrier *cb = (cds_barrier *)b;
	cds_atomic_store32(&cb->count, 0, 0, "pthread_barrier_destroy");
	return 0;
}

/* Read-write locks, in the style of GenMC's: a lock word per thread.
 * The pthread_rwlock_t (zero in PTHREAD_RWLOCK_INITIALIZER) holds 14
 * 32-bit words.  Word i (1..13) belongs to the thread whose number is i;
 * word 0 is shared by every other thread.  A thread's number is its
 * canonical id in -g mode, which is the same in every replay, and its
 * runtime id when fuzzing; a runtime id would differ between -g replays
 * (it follows creation order, which revisits change).
 *  - A reader takes its own word: a word holds the number of read locks
 *    its threads hold, or RWLOCK_WRITER.  On a word of its own, an acquire
 *    CAS 0 -> 1 that reads n > 0 finds the thread's own read locks (no one
 *    else writes the word while n > 0), and the thread stores n + 1: read
 *    locks nest, as POSIX allows.  On the shared word, a reader reads the
 *    count and CASes it to one more, retrying a CAS that lost a race with
 *    another reader, so any number of readers share the lock.
 *  - A writer takes every word in order with an acquire CAS 0 -> WRITER.
 *    While it waits it holds the words it took, so a reader whose word it
 *    holds waits as well (writer preference, as in GenMC, which POSIX
 *    allows; glibc prefers readers by default).  A thread's nested read
 *    locks never wait.
 *  - Unlock is a release RMW of the thread's own word: WRITER -> 0 (a
 *    writer, which then releases the other words in reverse order, so that
 *    a writer waiting for the first word finds every other word free), or
 *    one read lock fewer.
 * Where it must wait, a thread blocks in -g mode (assume): a later write of
 * the word revisits the read.  In fuzzing mode it yields and retries. */
#define RWLOCK_WORDS 14
#define RWLOCK_WRITER 0xffffffffu
#define RW_ACQ 2
#define RW_REL 3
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

/** The lock is taken: in -g block (a later write of the word revisits
 *  the read), when fuzzing yield before the caller retries. */
static void rwlock_wait(const char *pos)
{
	if (trust)
		cds_assume(0, pos);
	sched_yield();
}

/** One attempt to take a read lock.  0 on success, EBUSY if a writer holds
 *  the lock, EAGAIN if the thread holds too many read locks. */
static int rwlock_try_rd(pthread_rwlock_t *rw, const char *pos)
{
	int self = rwlock_self();
	uint32_t *w = rwlock_word(rw, self);
	cds_block_region(BLOCK_PRIM);
	if (self != 0) {
		uint32_t old = cds_atomic_compare_exchange32_v1(w, 0, 1, RW_ACQ, RW_ACQ, pos);
		if (old == 0)
			return 0;
		if (old == RWLOCK_WRITER)
			return EBUSY;
		if (old + 1 == RWLOCK_WRITER)
			return EAGAIN;
		cds_atomic_store32(w, old + 1, 0, pos);	/* nested: the word is ours */
		return 0;
	}
	while (true) {
		cds_block_region(BLOCK_PRIM);
		uint32_t v = cds_atomic_load32(w, RW_ACQ, pos);
		if (v == RWLOCK_WRITER)
			return EBUSY;
		if (v + 1 == RWLOCK_WRITER)
			return EAGAIN;
		if (rwlock_cas(w, v, v + 1, pos))
			return 0;
	}
}

/** One attempt to take the write lock: 0, or EBUSY (nothing taken). */
static int rwlock_try_wr(pthread_rwlock_t *rw, bool wait, const char *pos)
{
	for (int k = 0;k < RWLOCK_WORDS;k++) {
		while (cds_block_region(BLOCK_PRIM), !rwlock_cas(rwlock_word(rw, rwlock_nth(k)), 0, RWLOCK_WRITER, pos)) {
			if (!wait) {
				while (k-- > 0)
					cds_atomic_store32(rwlock_word(rw, rwlock_nth(k)), 0, RW_REL, pos);
				return EBUSY;
			}
			rwlock_wait(pos);
		}
	}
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
	int r;
	while ((r = rwlock_try_rd(rw, "pthread_rwlock_rdlock")) == EBUSY)
		rwlock_wait("pthread_rwlock_rdlock");
	return r;
}

int pthread_rwlock_tryrdlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_try_rd(rw, "pthread_rwlock_tryrdlock");
}

int pthread_rwlock_wrlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_try_wr(rw, true, "pthread_rwlock_wrlock");
}

int pthread_rwlock_trywrlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_try_wr(rw, false, "pthread_rwlock_trywrlock");
}

int pthread_rwlock_unlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	const char *pos = "pthread_rwlock_unlock";
	int self = rwlock_self();
	uint32_t *w = rwlock_word(rw, self);
	uint32_t old = model_rmwr_action_helper(w, RW_REL, pos);
	if (old == 0) {
		model_rmwc_action_helper(w, RW_REL, pos);
		model->assert_user_bug("pthread_rwlock_unlock() of a read-write lock the thread does not hold");
		return EPERM;
	}
	uint32_t nv = old == RWLOCK_WRITER ? 0 : old - 1;
	model_rmw_action_helper(w, nv, RW_REL, pos);
	*w = nv;
	if (old == RWLOCK_WRITER)
		for (int k = RWLOCK_WORDS - 1;k >= 0;k--)
			if (rwlock_nth(k) != self)
				cds_atomic_store32(rwlock_word(rw, rwlock_nth(k)), 0, RW_REL, pos);
	return 0;
}

int pthread_key_delete(pthread_key_t) {
	model_print("key_delete is called\n");
	return 0;
}

int pthread_cond_init(pthread_cond_t *p_cond, const pthread_condattr_t *attr) {
	cdsc::snapcondition_variable *v = new cdsc::snapcondition_variable();
	if (trust)
		v->set_word_location(p_cond);

	ModelExecution *execution = model->get_execution();
	execution->getCondMap()->put(p_cond, v);
	return 0;
}

int pthread_cond_wait(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex) {
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		pthread_cond_init(p_cond, NULL);
	if ( !execution->getMutexMap()->contains(p_mutex) )
		pthread_mutex_init(p_mutex, NULL);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	v->wait(*m);
	return 0;
}

static int cond_timedwait_mono(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex,
		uint64_t time);

/* Timed read-write lock operations: in fuzzing mode the thread retries
 * (yielding) until the deadline passes on the real clock.  In -g, time is
 * abstract: where the lock would block it times out, unless the timeout
 * repeats the thread's previous one with no write in between (trust.h);
 * then it blocks as the untimed operation does. */
static int rwlock_timed(pthread_rwlock_t *rw, bool wr, clockid_t clk,
		const struct timespec *abstime, const char *pos)
{
	createModelIfNotExist();
	uint64_t deadline = monotonic_deadline(clk, abstime);
	int mark = trust ? trust_timeout_mark() : 0;
	while (true) {
		int r = wr ? rwlock_try_wr(rw, false, pos) : rwlock_try_rd(rw, pos);
		if (r != EBUSY)
			return r;
		if (trust) {
			trust_timeout(rw, mark, pos);
			return ETIMEDOUT;
		}
		if (monotonic_now() >= deadline)
			return ETIMEDOUT;
		sched_yield();
	}
}

int pthread_rwlock_timedrdlock(pthread_rwlock_t *rw, const struct timespec *abstime) {
	return rwlock_timed(rw, false, CLOCK_REALTIME, abstime, "pthread_rwlock_timedrdlock");
}

int pthread_rwlock_timedwrlock(pthread_rwlock_t *rw, const struct timespec *abstime) {
	return rwlock_timed(rw, true, CLOCK_REALTIME, abstime, "pthread_rwlock_timedwrlock");
}

int pthread_rwlock_clockrdlock(pthread_rwlock_t *rw, clockid_t clk, const struct timespec *abstime) {
	return rwlock_timed(rw, false, clk, abstime, "pthread_rwlock_clockrdlock");
}

int pthread_rwlock_clockwrlock(pthread_rwlock_t *rw, clockid_t clk, const struct timespec *abstime) {
	return rwlock_timed(rw, true, clk, abstime, "pthread_rwlock_clockwrlock");
}

int pthread_cond_timedwait(pthread_cond_t *p_cond,
													 pthread_mutex_t *p_mutex, const struct timespec *abstime) {
	/* our condition variables ignore pthread_condattr_setclock */
	return cond_timedwait_mono(p_cond, p_mutex,
		monotonic_deadline(CLOCK_REALTIME, abstime));
}

/* glibc 2.30+: libstdc++ uses it for condition_variable waits on
 * steady_clock (wait_for, wait_until) */
int pthread_cond_clockwait(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex,
		clockid_t clk, const struct timespec *abstime) {
	return cond_timedwait_mono(p_cond, p_mutex, monotonic_deadline(clk, abstime));
}

static int cond_timedwait_mono(pthread_cond_t *p_cond, pthread_mutex_t *p_mutex,
		uint64_t time) {
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		pthread_cond_init(p_cond, NULL);
	if ( !execution->getMutexMap()->contains(p_mutex) )
		pthread_mutex_init(p_mutex, NULL);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	if (trust)
		return v->trust_timed_wait(*m) ? ETIMEDOUT : 0;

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
	// notify only one blocked thread
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		pthread_cond_init(p_cond, NULL);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);

	v->notify_one();
	return 0;
}

int pthread_cond_broadcast(pthread_cond_t *p_cond) {
	// notify all blocked threads
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		pthread_cond_init(p_cond, NULL);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);

	v->notify_all();
	return 0;
}

int pthread_cond_destroy(pthread_cond_t *p_cond) {
	ModelExecution *execution = model->get_execution();

	if (execution->getCondMap()->contains(p_cond)) {
		cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);
		delete v;
		execution->getCondMap()->remove(p_cond);
	}
	return 0;
}

/* https://github.com/lattera/glibc/blob/master/nptl/pthread_getattr_np.c */
int pthread_getattr_np(pthread_t t, pthread_attr_t *attr)
{
	ModelExecution *execution = model->get_execution();
	Thread *th = execution->get_pthread(t);

	struct pthread_attr *iattr = (struct pthread_attr *) attr;

	/* The sizes are subject to alignment.  */
	if (th != NULL) {
#if _STACK_GROWS_DOWN
		ASSERT(false);
#else
		iattr->stackaddr = (char *) th->get_stack_addr();
#endif

	} else {
		ASSERT(false);
	}

	return 0;
}

/* pthread_setname_np: see sysfutex.cc */

/* pthread_once: a model-visible state machine on the once word (0: not
 * run, 1: running, 2: done), so the initializer's writes happen before
 * every caller's return, as in glibc (acquire/release).  Without it the
 * program's calls went to libc, invisible to the model: callers raced on
 * data the initializer wrote. */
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
		return 0;
	}
	while (cds_block_region(BLOCK_PRIM), cds_atomic_load32(w, 2, "pthread_once") != 2) {
		if (trust)
			cds_assume(0, "pthread_once");
		sched_yield();
	}
	return 0;
}
