#include <stdio.h>
#include <algorithm>
#include <new>
#include <stdarg.h>
#include <errno.h>

#include "model.h"
#include "execution.h"
#include "cmodelint.h"
#include "action.h"
#include "schedule.h"
#include "common.h"
#include "clockvector.h"
#include "cyclegraph.h"
#include "datarace.h"
#include "threads-model.h"
#include "bugmessage.h"
#include "trust.h"
#include "fuzzer.h"

#ifdef COLLECT_STAT
static unsigned int atomic_load_count = 0;
static unsigned int atomic_store_count = 0;
static unsigned int atomic_rmw_count = 0;

static unsigned int atomic_fence_count = 0;
static unsigned int atomic_lock_count = 0;
static unsigned int atomic_trylock_count = 0;
static unsigned int atomic_unlock_count = 0;
static unsigned int atomic_notify_count = 0;
static unsigned int atomic_wait_count = 0;
static unsigned int atomic_timedwait_count = 0;
#endif

/**
 * Structure for holding small ModelChecker members that should be snapshotted
 */
struct model_snapshot_members {
	model_snapshot_members() :
		/* First thread created will have id INITIAL_THREAD_ID */
		next_thread_id(INITIAL_THREAD_ID),
		used_sequence_numbers(0),
		bugs(),
		asserted(false),
		thrd_writes(),
		thrd_reads(),
		vt_now(0)
	{
		struct timespec ts;
		model_clock_gettime(CLOCK_REALTIME, &ts);
		vt_base_real = (uint64_t)ts.tv_sec * 1000000000ULL + ts.tv_nsec;
		model_clock_gettime(CLOCK_MONOTONIC, &ts);
		vt_base_mono = (uint64_t)ts.tv_sec * 1000000000ULL + ts.tv_nsec;
	}

	~model_snapshot_members() {
		for (unsigned int i = 0;i < bugs.size();i++)
			delete bugs[i];
		bugs.clear();
	}

	unsigned int next_thread_id;
	modelclock_t used_sequence_numbers;
	SnapVector<bug_message *> bugs;
	/** @brief Incorrectly-ordered synchronization was made */
	bool asserted;
	/* fuzzing, per thread: actions with an effect other threads can see
	 * (atomic writes and RMWs, lock, unlock, notify, thread creation), and
	 * actions that only look (atomic reads, trylock): see check_lone_spin */
	SnapVector<unsigned int> thrd_writes;
	SnapVector<unsigned int> thrd_reads;
	/** @brief Fuzzing mode's virtual clock (see vclock): ns since the
	 *  execution began, and the real clocks then.  Snapshotted, so each
	 *  execution starts at 0. */
	uint64_t vt_now, vt_base_real, vt_base_mono;

	SNAPSHOTALLOC
};

/** @brief Constructor */
ModelExecution::ModelExecution(ModelChecker *m, Scheduler *scheduler) :
	model(m),
	params(NULL),
	scheduler(scheduler),
	thread_map(2),	/* We'll always need at least 2 threads */
	pthread_map(0),
	pthread_counter(2),
	action_trace(),
	obj_map(),
	condvar_waiters_map(),
	obj_thrd_map(),
	obj_wr_thrd_map(),
	obj_last_sc_map(),
	loc_width(),
	mutex_map(),
	cond_map(),
	thrd_last_action(1),
	thrd_last_fence_release(),
	priv(new struct model_snapshot_members ()),
	mo_graph(new CycleGraph()),
	fuzzer(new Fuzzer()),
	isfinished(false),
	main_pthread_exit(false)
{
	/* Initialize a model-checker thread, for special ModelActions */
	model_thread = new Thread(get_next_id());
	add_thread(model_thread);
	fuzzer->register_engine(m, this);
	scheduler->register_engine(this);
#ifdef TLS
	pthread_key_create(&pthreadkey, tlsdestructor);
#endif
}

/** @brief Destructor */
ModelExecution::~ModelExecution()
{
	for (unsigned int i = INITIAL_THREAD_ID;i < get_num_threads();i++)
		delete get_thread(int_to_id(i));

	delete mo_graph;
	delete priv;
}

int ModelExecution::get_execution_number() const
{
	return model->get_execution_number();
}

static SnapVector<action_list_t> * get_safe_ptr_vect_action(LocationMap<SnapVector<action_list_t> *> * hash, void * ptr)
{
	SnapVector<action_list_t> *tmp = hash->get(ptr);
	if (tmp == NULL) {
		tmp = new SnapVector<action_list_t>();
		hash->put(ptr, tmp);
	}
	return tmp;
}

static simple_action_list_t * get_safe_ptr_action(LocationMap<simple_action_list_t *> * hash, void * ptr)
{
	simple_action_list_t *tmp = hash->get(ptr);
	if (tmp == NULL) {
		tmp = new simple_action_list_t();
		hash->put(ptr, tmp);
	}
	return tmp;
}

static SnapVector<simple_action_list_t> * get_safe_ptr_vect_action(LocationMap<SnapVector<simple_action_list_t> *> * hash, void * ptr)
{
	SnapVector<simple_action_list_t> *tmp = hash->get(ptr);
	if (tmp == NULL) {
		tmp = new SnapVector<simple_action_list_t>();
		hash->put(ptr, tmp);
	}
	return tmp;
}

/**
 * When vectors of action lists are reallocated due to resize, the root address of
 * action lists may change. Hence we need to fix the parent pointer of the children
 * of root.
 */
static void fixup_action_list(SnapVector<action_list_t> * vec)
{
	for (uint i = 0;i < vec->size();i++) {
		action_list_t * list = &(*vec)[i];
		if (list != NULL)
			list->fixupParent();
	}
}

#ifdef COLLECT_STAT
static inline void record_atomic_stats(ModelAction * act)
{
	switch (act->get_type()) {
	case ATOMIC_WRITE:
		atomic_store_count++;
		break;
	case ATOMIC_RMW:
		atomic_load_count++;
		break;
	case ATOMIC_READ:
		atomic_rmw_count++;
		break;
	case ATOMIC_FENCE:
		atomic_fence_count++;
		break;
	case ATOMIC_LOCK:
		atomic_lock_count++;
		break;
	case ATOMIC_TRYLOCK:
		atomic_trylock_count++;
		break;
	case ATOMIC_UNLOCK:
		atomic_unlock_count++;
		break;
	case ATOMIC_NOTIFY_ONE:
	case ATOMIC_NOTIFY_ALL:
		atomic_notify_count++;
		break;
	case ATOMIC_WAIT:
		atomic_wait_count++;
		break;
	case ATOMIC_TIMEDWAIT:
		atomic_timedwait_count++;
	default:
		return;
	}
}

void print_atomic_accesses()
{
	model_print("atomic store  count: %u\n", atomic_store_count);
	model_print("atomic load   count: %u\n", atomic_load_count);
	model_print("atomic rmw    count: %u\n", atomic_rmw_count);

	model_print("atomic fence  count: %u\n", atomic_fence_count);
	model_print("atomic lock   count: %u\n", atomic_lock_count);
	model_print("atomic trylock count: %u\n", atomic_trylock_count);
	model_print("atomic unlock count: %u\n", atomic_unlock_count);
	model_print("atomic notify count: %u\n", atomic_notify_count);
	model_print("atomic wait   count: %u\n", atomic_wait_count);
	model_print("atomic timedwait count: %u\n", atomic_timedwait_count);
}
#endif
/** @return a thread ID for a new Thread */
thread_id_t ModelExecution::get_next_id()
{
	return priv->next_thread_id++;
}

/** @return the number of user threads created during this execution */
unsigned int ModelExecution::get_num_threads() const
{
	return priv->next_thread_id;
}

/** @return a sequence number for a new ModelAction */
modelclock_t ModelExecution::get_next_seq_num()
{
	return ++priv->used_sequence_numbers;
}

/** @return a sequence number for a new ModelAction */
modelclock_t ModelExecution::get_curr_seq_num()
{
	return priv->used_sequence_numbers;
}

/** Restore the last used sequence number when actions of a thread are postponed by Fuzzer */
void ModelExecution::restore_last_seq_num()
{
	priv->used_sequence_numbers--;
}

/**
 * @brief Should the current action wake up a given thread?
 *
 * @param curr The current action
 * @param thread The thread that we might wake up
 * @return True, if we should wake up the sleeping thread; false otherwise
 */
bool ModelExecution::should_wake_up(const ModelAction * asleep) const
{
	/* The sleep is literally sleeping */
	switch (asleep->get_type()) {
		case THREAD_SLEEP:
			if (fuzzer->shouldWake(asleep))
				return true;
			break;
		case ATOMIC_WAIT:
		case ATOMIC_TIMEDWAIT:
			if (fuzzer->waitShouldWakeUp(asleep))
				return true;
			break;
		default:
			return false;
	}

	return false;
}

/* Fuzzing mode's virtual clock.  The program's clocks, the deadlines of
 * timed waits and the length of sleeps all use it, so a timed wait times
 * out only once virtual time reaches its deadline, and a sleep lasts as
 * long as asked in program-visible time.  Time advances by 1 us per model
 * action and per clock read (so busy loops on the clock end), and, when
 * every thread is blocked or asleep, jumps to the earliest deadline
 * (Scheduler::select_next_thread).  It used to be the real clock, while
 * an execution with every thread blocked woke a random sleeper: timed
 * waits expired long before their deadline (a 30 s wait before a 50 ms
 * one) and sleeps took no time.  -g has its own clock (TrustDriver::
 * virtualTime). */
static bool realtime_family(clockid_t clk)
{
	return clk == CLOCK_REALTIME || clk == CLOCK_REALTIME_COARSE ||
		clk == CLOCK_TAI || clk == CLOCK_REALTIME_ALARM;
}

uint64_t ModelExecution::vclock(clockid_t clk) const
{
	return (realtime_family(clk) ? priv->vt_base_real : priv->vt_base_mono) + priv->vt_now;
}

uint64_t ModelExecution::vclock_read(clockid_t clk)
{
	priv->vt_now += 1000;
	return vclock(clk);
}

void ModelExecution::vclock_advance_to(uint64_t mono)
{
	if (mono > priv->vt_base_mono + priv->vt_now)
		priv->vt_now = mono - priv->vt_base_mono;
}

/** When a sleeping or timed-waiting thread's pending action expires, on
 *  the virtual monotonic clock (0: never). */
uint64_t ModelExecution::wake_time(const ModelAction *a) const
{
	switch (a->get_type()) {
	case THREAD_SLEEP:
		return model_ns_add(a->get_time(), a->get_value());
	case ATOMIC_WAIT:
	case ATOMIC_TIMEDWAIT:
		return a->get_time();
	default:
		return 0;
	}
}

void ModelExecution::wake_up_sleeping_actions(const ModelAction *curr)
{
	/* -g: wakeups by elapsed time are not deterministic; see
	 * TrustDriver::selectThread */
	if (trust)
		return;
	priv->vt_now += 1000;	/* each action takes 1 us of virtual time */
	/* a write, unlock or exit may free what a timed lock or join retries
	 * for: its pause ends at once (review round 3, finding 13) */
	bool frees = curr->is_write() || curr->is_unlock() || curr->get_type() == THREAD_FINISH;
	for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
		thread_id_t tid = int_to_id(i);
		if (scheduler->is_sleep_set(tid)) {
			Thread *thr = get_thread(tid);
			ModelAction * pending = thr->get_pending();
			if (pending != NULL && (should_wake_up(pending) ||
					(thr->retry_pause && frees && pending->is_sleep() && tid != curr->get_tid()))) {
				/* Remove this thread from sleep set */
				scheduler->remove_sleep(thr);

				if (pending->is_sleep()) {
					thr->set_wakeup_state(true);
				} else if (pending->is_wait()) {
					thr->set_wakeup_state(true);
					remove_condvar_waiter(thr);
				}
			}
		}
	}
}

void ModelExecution::remove_condvar_waiter(Thread *thr)
{
	ModelAction *pending = thr->get_pending();
	if (pending == NULL || !pending->is_wait())
		return;
	thread_id_t tid = thr->get_id();
	simple_action_list_t *waiters = get_safe_ptr_action(&condvar_waiters_map, pending->get_location());
	for (sllnode<ModelAction *> * rit = waiters->begin();rit != NULL;rit=rit->getNext()) {
		if (rit->getVal()->get_tid() == tid) {
			waiters->erase(rit);
			break;
		}
	}

	/* Set ETIMEDOUT error */
	if (pending->is_timedwait())
		thr->set_return_value(ETIMEDOUT);
}

void ModelExecution::assert_bug(const char *msg)
{
	priv->bugs.push_back(new bug_message(msg));
	/* -G runs on past a bug (ModelChecker::park_after_bug) */
	if (!(trust && model->params.trustall))
		set_assert();
}

/** @return True, if any bugs have been reported for this execution */
bool ModelExecution::have_bug_reports() const
{
	return priv->bugs.size() != 0;
}

SnapVector<bug_message *> * ModelExecution::get_bugs() const
{
	return &priv->bugs;
}

/**
 * Check whether the current trace has triggered an assertion which should halt
 * its execution.
 *
 * @return True, if the execution should be aborted; false otherwise
 */
bool ModelExecution::has_asserted() const
{
	return priv->asserted;
}

/**
 * Trigger a trace assertion which should cause this execution to be halted.
 * This can be due to a detected bug or due to an infeasibility that should
 * halt ASAP.
 */
void ModelExecution::set_assert()
{
	priv->asserted = true;
}

/**
 * Check if we are in a deadlock. Should only be called at the end of an
 * execution, although it should not give false positives in the middle of an
 * execution (there should be some ENABLED thread).
 *
 * @return True if program is in a deadlock; false otherwise
 */
bool ModelExecution::main_exited() const
{
	if (trust || main_pthread_exit || get_num_threads() <= MAIN_THREAD_ID)
		return false;
	return get_thread(int_to_id(MAIN_THREAD_ID))->is_complete();
}

unsigned int ModelExecution::thread_writes(thread_id_t tid) const
{
	unsigned int t = id_to_int(tid);
	return t < priv->thrd_writes.size() ? priv->thrd_writes[t] : 0;
}

unsigned int ModelExecution::thread_reads(thread_id_t tid) const
{
	unsigned int t = id_to_int(tid);
	return t < priv->thrd_reads.size() ? priv->thrd_reads[t] : 0;
}

bool ModelExecution::others_can_run(thread_id_t self) const
{
	for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
		thread_id_t tid = int_to_id(i);
		if (tid == self)
			continue;
		if (is_enabled(tid) || scheduler->is_sleep_set(tid))
			return true;
	}
	return false;
}

#define LONE_SPIN_LIMIT 10000
/* Fuzzing: spin loop iterations (or yields) with no atomic write while no
 * other thread can run can never end: nothing can change what they read.  Without this the run spun silently until memory ran out (each
 * iteration adds actions).  -g blocks such loops instead (cds_spin_exit),
 * and reports the blocked execution as a deadlock. */
void ModelExecution::check_lone_spin(unsigned int writes_at_start, const char *what)
{
	Thread *th = thread_current();
	thread_id_t self = th->get_id();
	if (thread_writes(self) != writes_at_start || others_can_run(self)) {
		th->spin_run = 0;
		return;
	}
	/* a fuzzing read may return an older write, so one iteration that saw
	 * nothing new proves nothing: ask for many in a row */
	if (++th->spin_run < LONE_SPIN_LIMIT)
		return;
	model_print("Livelock: %s\n", what);
	model->assert_user_bug("Deadlock detected (livelock: the only thread that can run spins without effect)");
}

bool ModelExecution::is_deadlocked() const
{
	if (main_exited())
		return false;
	bool blocking_threads = false;
	for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
		thread_id_t tid = int_to_id(i);
		if (is_enabled(tid))
			return false;
		Thread *t = get_thread(tid);
		if (!t->is_model_thread() && t->get_pending())
			blocking_threads = true;
	}
	return blocking_threads;
}

/**
 * Check if this is a complete execution. That is, have all thread completed
 * execution (rather than exiting because sleep sets have forced a redundant
 * execution).
 *
 * @return True if the execution is complete.
 */
/** @return true if some thread is blocked by a failed assume() */
bool ModelExecution::has_assume_blocked() const
{
	for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
		Thread *t = get_thread(int_to_id(i));
		if (!t->is_complete() && t->get_pending() &&
				(t->get_pending()->get_type() == ASSUME_FAIL ||
				 ((t->get_pending()->get_type() == ZNE_WAIT || t->get_pending()->get_type() == TIMEOUT_WAIT) &&
					!const_cast<ModelExecution *>(this)->check_action_enabled(t->get_pending()))))
			return true;
	}
	return false;
}

bool ModelExecution::is_complete_execution() const
{
	if (main_exited())
		return true;
	for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++)
		if (is_enabled(int_to_id(i)))
			return false;
	return true;
}

/* The plain contents of an access's width: reading 8 bytes for a narrower
 * location would take in its neighbours (or fault at the end of a page). */
/* An atomic write's value goes to memory when the model executes it, not
 * when its thread resumes: other threads may run in between, and a
 * conversion (convertNonAtomicStore) must find the latest value there.
 * The instrumentation does not store it again. */
static void write_plain_value(void *location, int size, uint64_t value)
{
	switch (size) {
	case 1: *(volatile uint8_t *)location = (uint8_t)value; break;
	case 2: *(volatile uint16_t *)location = (uint16_t)value; break;
	case 4: *(volatile uint32_t *)location = (uint32_t)value; break;
	case 8: *(volatile uint64_t *)location = value; break;
	}
}

static uint64_t read_plain_value(const void *location, int size)
{
	switch (size) {
	case 1: return *(const uint8_t *)location;
	case 2: return *(const uint16_t *)location;
	case 4: return *(const uint32_t *)location;
	default: return *(const uint64_t *)location;	/* 8, or unknown */
	}
}

ModelAction * ModelExecution::convertNonAtomicStore(void * location, int size) {
	uint64_t value = read_plain_value(location, size);
	modelclock_t storeclock;
	thread_id_t storethread;
	getStoreThreadAndClock(location, &storethread, &storeclock);
	setAtomicStoreFlag(location);
	ModelAction * act = new ModelAction(NONATOMIC_WRITE, memory_order_relaxed, location, value, get_thread(storethread));
	act->set_seq_number(storeclock);
	/* Its clock vector: the store thread's current one, with the thread's
	 * own entry set back to the store's clock (create_cv).  Taking the
	 * thread's action at the store's clock instead meant a backwards walk
	 * of the trace (quadratic over a plainly initialised array) and, once
	 * -m had collected that action, an older action's vector without the
	 * synchronisation the thread had at the store.  The current vector can
	 * only add writes that do not happen before the store, and those race
	 * with it: every write to the location since the store converted it
	 * first, so it is exact for race-free programs. */
	add_normal_write_to_lists(act, storeclock == 0 ? NULL : get_last_action(storethread));
	add_write_to_lists(act);
	w_modification_order(act);
	if (trust)
		trust->onNAWrite(act, storethread);
	return act;
}

/* Fuzzing: atomic accesses of different widths to overlapping bytes.
 * The model keeps a write history per address, and an access sees only
 * the history at its own address: a 4-byte load of the upper half of an
 * 8-byte atomic, or an 8-byte load after a 4-byte store into it, read a
 * stale value.  When an access overlaps locations accessed with another
 * width (or at another address), forget the model state of all of them
 * and make their bytes plain again: the access then converts the current
 * memory contents, the latest write in execution order, into a store
 * (convertNonAtomicStore) and goes on from there.  Accesses of one width
 * cost one lookup: only the first sized access at an address looks at
 * its neighbours. */
void ModelExecution::check_access_width(ModelAction *curr)
{
	uintptr_t s = curr->get_access_size();
	const void *loc = curr->get_location();
	uintptr_t w = loc_width.get(loc);
	if (w == s)
		return;
	uintptr_t a = (uintptr_t)loc, lo = a, hi = a + s;
	bool mixed = w != 0;
	if (!mixed) {
		/* first sized access here: inside a wider location, or covering
		 * the start of another one? */
		for (uintptr_t b = a - 7;b < a + s;b++) {
			if (b == a)
				continue;
			uintptr_t bw = loc_width.get((const void *)b);
			if (bw != 0 && b + bw > a && b < a + s) {
				mixed = true;
				break;
			}
		}
	}
	if (!mixed) {
		loc_width.put(loc, s);
		return;
	}
	/* the overlapping region, closed under overlap */
	bool grew = true;
	while (grew) {
		grew = false;
		for (uintptr_t b = lo - 7;b < hi;b++) {
			uintptr_t bw = loc_width.get((const void *)b);
			if (bw != 0 && b + bw > lo && b < hi && (b < lo || b + bw > hi)) {
				if (b < lo)
					lo = b;
				if (b + bw > hi)
					hi = b + bw;
				grew = true;
			}
		}
	}
	for (uintptr_t b = lo;b < hi;b++) {
		forget_location((const void *)b);
		clearAtomicStoreFlag((const void *)b);
	}
	loc_width.put(loc, s);
}

/* Must the location's current contents become a model store before an
 * atomic access?  Yes if they were written plainly since the last atomic
 * access (or never accessed), and also if the model has no write at all
 * for the location although its shadow says atomic: an atomic access of
 * another width or address covered it (a 4-byte load inside an 8-byte
 * atomic; GLib and GStreamer do this), and its candidate set would
 * otherwise be empty. */
bool ModelExecution::needsConversion(const void *location)
{
	if (hasNonAtomicStore(location))
		return true;
	SnapVector<simple_action_list_t> *lists = obj_wr_thrd_map.get(location);
	if (lists != NULL)
		for (unsigned int i = 0;i < lists->size();i++)
			if (!(*lists)[i].empty())
				return false;
	return true;
}

/**
 * Processes a read model action.
 * @param curr is the read model action to process.
 * @param rf_set is the set of model actions we can possibly read from
 * @return True if the read can be pruned from the thread map list.
 */
bool ModelExecution::process_read(ModelAction *curr, SnapVector<ModelAction *> * rf_set)
{
	SnapVector<ModelAction *> * priorset = new SnapVector<ModelAction *>();
	if (needsConversion(curr->get_location())) {
		ModelAction * nonatomicstore = convertNonAtomicStore(curr->get_location(), curr->get_access_size());
		rf_set->push_back(nonatomicstore);
	}

	// Remove writes that violate read modification order
	/*
	   uint i = 0;
	   while (i < rf_set->size()) {
	        ModelAction * rf = (*rf_set)[i];
	        if (!r_modification_order(curr, rf, NULL, NULL, true)) {
	                (*rf_set)[i] = rf_set->back();
	                rf_set->pop_back();
	        } else
	                i++;
	   }*/

	if (trust) {
		/* TruSt mode: the driver chooses among the consistent writes */
		SnapVector<ModelAction *> feasible;
		for (unsigned int i = 0;i < rf_set->size();i++) {
			bool cp = false;
			priorset->clear();
			curr->set_cas_read_mo((*rf_set)[i]->get_write_value());
			if (!r_modification_order(curr, (*rf_set)[i], priorset, &cp))
				continue;
			ClockVector *acqcv = curr->is_acquire() ? get_hb_from_write((*rf_set)[i]) : NULL;
			if (trust->scFeasible(curr, (*rf_set)[i], acqcv))
				feasible.push_back((*rf_set)[i]);
		}
		ModelAction *rf = trust->chooseRF(curr, &feasible);
		if (rf == NULL) {
			/* abandoned execution: read something so that the runtime
			 * stays sane until the execution is stopped */
			rf = feasible.size() > 0 ? feasible[0] : (*rf_set)[0];
		}
		curr->set_cas_read_mo(rf->get_write_value());
		bool canprune = false;
		priorset->clear();
		if (r_modification_order(curr, rf, priorset, &canprune)) {
			for(unsigned int i=0;i<priorset->size();i++)
				mo_graph->addEdge((*priorset)[i], rf);
		}
		read_from(curr, rf);
		get_thread(curr)->set_return_value(rf->get_write_value());
		delete priorset;
		ClockVector * hbcv = get_hb_from_write(rf);
		if (hbcv != NULL)
			get_thread(curr)->get_acq_fence_cv()->merge(hbcv);
		return false;
	}

	ModelAction *fallback = NULL;
	while(true) {
		if (rf_set->empty()) {
			/* every candidate is inconsistent with what the reading
			 * thread has seen: a history the model only partly saw
			 * (writes of other widths, uninstrumented code).  Read the
			 * location's current contents, as a store after everything
			 * that happens before it; if even that is inconsistent (a
			 * store recorded at clock 0 counts as an initial value),
			 * read it without ordering it. */
			if (fallback == NULL) {
				fallback = convertNonAtomicStore(curr->get_location(), curr->get_access_size());
				rf_set->push_back(fallback);
			} else {
				curr->set_cas_read_mo(fallback->get_write_value());
				read_from(curr, fallback);
				get_thread(curr)->set_return_value(fallback->get_write_value());
				delete priorset;
				ClockVector * hbcv = get_hb_from_write(fallback);
				if (hbcv != NULL)
					get_thread(curr)->get_acq_fence_cv()->merge(hbcv);
				return false;
			}
		}
		int index = fuzzer->selectWrite(curr, rf_set);

		ModelAction *rf = (*rf_set)[index];

		ASSERT(rf);
		bool canprune = false;
		curr->set_cas_read_mo(rf->get_write_value());
		if (r_modification_order(curr, rf, priorset, &canprune)) {
			for(unsigned int i=0;i<priorset->size();i++) {
				mo_graph->addEdge((*priorset)[i], rf);
			}
			read_from(curr, rf);
			get_thread(curr)->set_return_value(rf->get_write_value());
			delete priorset;
			//Update acquire fence clock vector
			ClockVector * hbcv = get_hb_from_write(rf);
			if (hbcv != NULL)
				get_thread(curr)->get_acq_fence_cv()->merge(hbcv);
			return canprune && (curr->get_type() == ATOMIC_READ);
		}
		priorset->clear();
		(*rf_set)[index] = rf_set->back();
		rf_set->pop_back();
	}
}

/**
 * Processes a lock, trylock, or unlock model action.  @param curr is
 * the read model action to process.
 *
 * The try lock operation checks whether the lock is taken.  If not,
 * it falls to the normal lock operation case.  If so, it returns
 * fail.
 *
 * The lock operation has already been checked that it is enabled, so
 * it just grabs the lock and synchronizes with the previous unlock.
 *
 * The unlock operation has to re-enable all of the threads that are
 * waiting on the lock.
 *
 * @return True if synchronization was updated; false otherwise
 */
bool ModelExecution::process_mutex(ModelAction *curr)
{
	cdsc::mutex *mutex = curr->get_mutex();
	struct cdsc::mutex_state *state = NULL;

	if (mutex)
		state = mutex->get_state();

	switch (curr->get_type()) {
	case ATOMIC_TRYLOCK: {
		bool success = !state->locked;
		curr->set_try_lock(success);
		if (!success) {
			get_thread(curr)->set_return_value(0);
			break;
		}
		get_thread(curr)->set_return_value(1);
	}
	//otherwise fall into the lock case
	case ATOMIC_LOCK: {
		//TODO: FIND SOME BETTER WAY TO CHECK LOCK INITIALIZED OR NOT
		//if (curr->get_cv()->getClock(state->alloc_tid) <= state->alloc_clock)
		//	assert_bug("Lock access before initialization");

		// TODO: lock count for recursive mutexes
		state->locked = get_thread(curr);
		ModelAction *unlock = get_last_unlock(curr);
		//synchronize with the previous unlock statement
		if (unlock != NULL) {
			synchronize(unlock, curr);
			return true;
		}
		break;
	}
	case ATOMIC_WAIT: {
		Thread *curr_thrd = get_thread(curr);
		/* wake up the other threads */
		for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
			Thread *t = get_thread(int_to_id(i));
			if (t->waiting_on() == curr_thrd && t->get_pending()->is_lock())
				scheduler->wake(t);
		}

		/* unlock the lock - after checking who was waiting on it */
		state->locked = NULL;

		/* disable this thread */
		simple_action_list_t * waiters = get_safe_ptr_action(&condvar_waiters_map, curr->get_location());
		waiters->push_back(curr);
		curr_thrd->set_pending(curr);	// Forbid this thread to stash a new action

		/* -g: no random spurious failure (exploration must replay
		 * deterministically); the wait blocks until notified */
		if (!trust && fuzzer->waitShouldFail(curr))		// If wait should fail spuriously,
			scheduler->add_sleep(curr_thrd);	// place this thread into THREAD_SLEEP_SET
		else
			scheduler->sleep(curr_thrd);

		break;
	}
	case ATOMIC_TIMEDWAIT: {
		Thread *curr_thrd = get_thread(curr);
		/* -g: no wall-clock timeout; the waiter sits in the sleep set and
		 * TrustDriver::selectThread times it out only when no other
		 * thread can run */
		bool expired = !trust && !fuzzer->randomizeWaitTime(curr);

		/* wake up the other threads */
		for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
			Thread *t = get_thread(int_to_id(i));
			if (t->waiting_on() == curr_thrd && t->get_pending()->is_lock())
				scheduler->wake(t);
		}

		/* unlock the lock - after checking who was waiting on it */
		state->locked = NULL;
		if (expired) {
			/* the deadline has passed: time out at once, but still
			 * release the mutex (the caller relocks it), so a loop
			 * polling with wait_for(0) lets others take it (review
			 * round 3, finding 16) */
			curr_thrd->set_return_value(ETIMEDOUT);
			return false;
		}

		/* disable this thread */
		simple_action_list_t * waiters = get_safe_ptr_action(&condvar_waiters_map, curr->get_location());
		waiters->push_back(curr);
		curr_thrd->set_pending(curr);	// Forbid this thread to stash a new action
		scheduler->add_sleep(curr_thrd);
		/* the wait returns 0 unless it times out (remove_condvar_waiter
		 * then sets ETIMEDOUT): a notify sets no return value, so the
		 * thread would otherwise return that of its previous action,
		 * e.g. the ETIMEDOUT of an earlier timed wait */
		curr_thrd->set_return_value(0);
		break;
	}
	case ATOMIC_UNLOCK: {
		// TODO: lock count for recursive mutexes
		/* wake up the other threads */
		Thread *curr_thrd = get_thread(curr);
		for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
			Thread *t = get_thread(int_to_id(i));
			if (t->waiting_on() == curr_thrd && t->get_pending()->is_lock())
				scheduler->wake(t);
		}

		/* unlock the lock - after checking who was waiting on it */
		state->locked = NULL;
		break;
	}
	case ATOMIC_NOTIFY_ALL: {
		simple_action_list_t *waiters = get_safe_ptr_action(&condvar_waiters_map, curr->get_location());
		//activate all the waiting threads
		for (sllnode<ModelAction *> * rit = waiters->begin();rit != NULL;rit=rit->getNext()) {
			Thread * thread = get_thread(rit->getVal());
			if (thread->is_complete())
				continue;
			scheduler->wake(thread);
			thread->set_wakeup_state(true);
		}
		waiters->clear();
		break;
	}
	case ATOMIC_NOTIFY_ONE: {
		simple_action_list_t *waiters = get_safe_ptr_action(&condvar_waiters_map, curr->get_location());
		if (waiters->size() != 0) {
			Thread * thread = fuzzer->selectNotify(waiters);
			/* a list entry always belongs to a thread still blocked in
			 * that wait (remove_condvar_waiter); a finished thread
			 * (possibly FREED: its context is gone) must never run again */
			if (!thread->is_complete()) {
				scheduler->wake(thread);
				thread->set_wakeup_state(true);
			}
		}
		break;
	}

	default:
		ASSERT(0);
	}
	return false;
}

/**
 * Process a write ModelAction
 * @param curr The ModelAction to process
 * @return True if the mo_graph was updated or promises were resolved
 */
void ModelExecution::process_write(ModelAction *curr)
{
	w_modification_order(curr);
	get_thread(curr)->set_return_value(VALUE_NONE);
}

/**
 * Process a fence ModelAction
 * @param curr The ModelAction to process
 * @return True if synchronization was updated
 */
void ModelExecution::process_fence(ModelAction *curr)
{
	/*
	 * fence-relaxed: no-op
	 * fence-release: only log the occurence (not in this function), for
	 *   use in later synchronization
	 * fence-acquire (this function): search for hypothetical release
	 *   sequences
	 * fence-seq-cst: MO constraints formed in {r,w}_modification_order
	 */
	if (curr->is_acquire()) {
		curr->get_cv()->merge(get_thread(curr)->get_acq_fence_cv());
	}
}

/**
 * @brief Process the current action for thread-related activity
 *
 * Performs current-action processing for a THREAD_* ModelAction. Proccesses
 * may include setting Thread status, completing THREAD_FINISH/THREAD_JOIN
 * synchronization, etc.  This function is a no-op for non-THREAD actions
 * (e.g., ATOMIC_{READ,WRITE,RMW,LOCK}, etc.)
 *
 * @param curr The current action
 * @return True if synchronization was updated or a thread completed
 */
void ModelExecution::process_thread_action(ModelAction *curr)
{
	switch (curr->get_type()) {
	case THREAD_CREATE: {
		thrd_t *thrd = (thrd_t *)curr->get_location();
		struct thread_params *params = (struct thread_params *)curr->get_value();
		Thread *th = new Thread(get_next_id(), thrd, params->func, params->arg, get_thread(curr));
		curr->set_thread_operand(th);
		get_thread(curr)->rwlock_child(th);
		add_thread(th);
		th->set_creation(curr);
		if (trust)
			trust->onThreadCreate(curr, th);
		break;
	}
	case PTHREAD_CREATE: {
		/* the whole pthread_t: storing only 32 bits left the caller's
		 * upper half, so wrappers that pass real handles through
		 * (sysfutex.cc real_thread) took it for a real thread */
		(*(pthread_t *)curr->get_location()) = pthread_counter++;

		struct pthread_params *params = (struct pthread_params *)curr->get_value();
		Thread *th = new Thread(get_next_id(), NULL, params->func, params->arg, get_thread(curr));
		curr->set_thread_operand(th);
		get_thread(curr)->rwlock_child(th);
		add_thread(th);
		th->set_creation(curr);

		if ( pthread_map.size() < pthread_counter )
			pthread_map.resize( pthread_counter );
		pthread_map[ pthread_counter-1 ] = th;
		if (trust)
			trust->onThreadCreate(curr, th);

		break;
	}
	case THREAD_JOIN: {
		Thread *blocking = curr->get_thread_operand();
		ModelAction *act = get_last_action(blocking->get_id());
		synchronize(act, curr);
		get_thread(curr)->rwlock_joined(blocking);
		break;
	}
	case PTHREAD_JOIN: {
		Thread *blocking = curr->get_thread_operand();
		ModelAction *act = get_last_action(blocking->get_id());
		synchronize(act, curr);
		get_thread(curr)->rwlock_joined(blocking);
		break;
	}

	case THREADONLY_FINISH:
	case THREAD_FINISH: {
		Thread *th = get_thread(curr);
		if (curr->get_type() == THREAD_FINISH &&
				th == model->getInitThread()) {
			th->complete();
			setFinished();
			break;
		}
		if (th == model->getInitThread())
			setMainPthreadExit();

		/* Wake up any joining threads */
		for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
			Thread *waiting = get_thread(int_to_id(i));
			if (waiting->waiting_on() == th &&
					waiting->get_pending()->is_thread_join())
				scheduler->wake(waiting);
		}
		th->complete();
		if (trust) {
			/* main may be waiting for every thread to finish */
			Thread *init = model->getInitThread();
			ModelAction *p = init->get_pending();
			if (p != NULL && p->get_type() == THREAD_FINISH && !init->is_complete())
				scheduler->wake(init);
		}
		break;
	}
	case THREAD_START: {
		break;
	}
	case THREAD_SLEEP: {
		Thread *th = get_thread(curr);
		th->set_pending(curr);
		scheduler->add_sleep(th);
		break;
	}
	default:
		break;
	}
}

/**
 * Initialize the current action by performing one or more of the following
 * actions, as appropriate: merging RMWR and RMWC/RMW actions,
 * manipulating backtracking sets, allocating and
 * initializing clock vectors, and computing the promises to fulfill.
 *
 * @param curr The current action, as passed from the user context; may be
 * freed/invalidated after the execution of this function, with a different
 * action "returned" its place (pass-by-reference)
 * @return True if curr is a newly-explored action; false otherwise
 */
bool ModelExecution::initialize_curr_action(ModelAction **curr)
{
	if ((*curr)->is_rmwc() || (*curr)->is_rmw()) {
		ModelAction *newcurr = process_rmw(*curr);
		delete *curr;

		*curr = newcurr;
		return false;
	} else {
		ModelAction *newcurr = *curr;

		newcurr->set_seq_number(get_next_seq_num());
		/* Always compute new clock vector */
		newcurr->create_cv(get_parent_action(newcurr->get_tid()));

		/* Assign most recent release fence */
		newcurr->set_last_fence_release(get_last_fence_release(newcurr->get_tid()));

		return true;	/* This was a new ModelAction */
	}
}

/**
 * @brief Establish reads-from relation between two actions
 *
 * Perform basic operations involved with establishing a concrete rf relation,
 * including setting the ModelAction data and checking for release sequences.
 *
 * @param act The action that is reading (must be a read)
 * @param rf The action from which we are reading (must be a write)
 *
 * @return True if this read established synchronization
 */

void ModelExecution::read_from(ModelAction *act, ModelAction *rf)
{
	ASSERT(rf);
	ASSERT(rf->is_write());

	act->set_read_from(rf);
	if (act->is_acquire()) {
		ClockVector *cv = get_hb_from_write(rf);
		if (cv == NULL)
			return;
		act->get_cv()->merge(cv);
	}
}

/**
 * @brief Synchronizes two actions
 *
 * When A synchronizes with B (or A --sw-> B), B inherits A's clock vector.
 * This function performs the synchronization as well as providing other hooks
 * for other checks along with synchronization.
 *
 * @param first The left-hand side of the synchronizes-with relation
 * @param second The right-hand side of the synchronizes-with relation
 * @return True if the synchronization was successful (i.e., was consistent
 * with the execution order); false otherwise
 */
bool ModelExecution::synchronize(const ModelAction *first, ModelAction *second)
{
	if (*second < *first) {
		ASSERT(0);	//This should not happend
		return false;
	}
	return second->synchronize_with(first);
}

/**
 * @brief Check whether a model action is enabled.
 *
 * Checks whether an operation would be successful (i.e., is a lock already
 * locked, or is the joined thread already complete).
 *
 * For yield-blocking, yields are never enabled.
 *
 * @param curr is the ModelAction to check whether it is enabled.
 * @return a bool that indicates whether the action is enabled.
 */
bool ModelExecution::check_action_enabled(ModelAction *curr) {
	switch (curr->get_type()) {
	case ATOMIC_LOCK: {
		cdsc::mutex *lock = curr->get_mutex();
		struct cdsc::mutex_state *state = lock->get_state();
		if (state->locked) {
			Thread *lock_owner = (Thread *)state->locked;
			Thread *curr_thread = get_thread(curr);
			if (lock_owner == curr_thread && state->type == PTHREAD_MUTEX_RECURSIVE) {
				return true;
			}

			return false;
		}
		break;
	}
	case THREAD_JOIN:
	case PTHREAD_JOIN: {
		Thread *blocking = curr->get_thread_operand();
		if (!blocking->is_complete()) {
			return false;
		}
		break;
	}
	case ASSUME_FAIL:
		return false;
	case ZNE_WAIT:
		return trust == NULL || trust->zneMayPass(curr);
	case TIMEOUT_WAIT:
		return trust == NULL || trust->timeoutMayPass(curr);
	case THREAD_FINISH: {
		/* TruSt mode follows GenMC: returning from main does not end the
		 * program; main's exit waits for the other threads. */
		if (trust && get_thread(curr) == model->getInitThread()) {
			for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
				Thread *t = get_thread(int_to_id(i));
				if (t != get_thread(curr) && !t->is_complete())
					return false;
			}
		}
		break;
	}
	case THREAD_SLEEP: {
		if (!fuzzer->shouldSleep(curr))
			return false;
		break;
	}
	default:
		return true;
	}

	return true;
}

/**
 * This is the heart of the model checker routine. It performs model-checking
 * actions corresponding to a given "current action." Among other processes, it
 * calculates reads-from relationships, updates synchronization clock vectors,
 * forms a memory_order constraints graph, and handles replay/backtrack
 * execution when running permutations of previously-observed executions.
 *
 * @param curr The current action to process
 * @return The ModelAction that is actually executed; may be different than
 * curr
 */
ModelAction * ModelExecution::check_current_action(ModelAction *curr)
{
	ASSERT(curr);
	bool trustRmwPart = false, trustSkip = false;
	if (trust) {
		trustRmwPart = curr->is_rmw();
		trustSkip = curr->is_rmwc();	/* failed CAS: its read is the event */
		if (trustRmwPart) {
			/* RMW atomicity: is the write we read from already read by
			 * another successful RMW?  (addRMWEdge would ignore it.) */
			ModelAction *lastread = get_last_action(curr->get_tid());
			CycleNode *node = mo_graph->getNode_noCreate(lastread->get_reads_from());
			if (node != NULL && node->getRMW() != NULL)
				trust->noteAtomicityViolation();
		}
	}
	bool newly_explored = initialize_curr_action(&curr);
	if (!trust) {
		/* (an RMW that writes back the value it read changes nothing a
		 * lone spinner could see: a failed test-and-set is a look) */
		bool noop = curr->is_rmw() && curr->get_reads_from() != NULL &&
			curr->get_reads_from()->get_write_value() == curr->get_write_value();
		bool effect = (curr->is_write() && !noop) || curr->is_lock() || curr->is_unlock() ||
									curr->is_notify() || curr->is_create();
		bool look = !effect && (curr->is_read() || curr->is_trylock() || noop);
		if (effect || look) {
			SnapVector<unsigned int> &v = effect ? priv->thrd_writes : priv->thrd_reads;
			unsigned int t = id_to_int(curr->get_tid());
			if (v.size() <= t)
				v.resize(t + 1);	/* zero-filled */
			v[t]++;
		}
	}
	if (trust && !trustSkip)
		trust->beginAction(curr, trustRmwPart);
	if (!trust && newly_explored && curr->get_access_size() != 0 &&
			(curr->is_read() || curr->get_type() == ATOMIC_WRITE || curr->get_type() == ATOMIC_INIT))
		check_access_width(curr);

	DBG();

	wake_up_sleeping_actions(curr);

	/* If the location still holds a value written non-atomically (or a
	 * static initializer), record that store in modification order before
	 * this atomic store overwrites it, so later reads can still see it. */
	if (newly_explored && curr->get_type() == ATOMIC_WRITE &&
			needsConversion(curr->get_location()))
		convertNonAtomicStore(curr->get_location(), curr->get_access_size());

	SnapVector<ModelAction *> * rf_set = NULL;
	bool canprune = false;
	/* Build may_read_from set for newly-created actions */
	if (curr->is_read() && newly_explored) {
		rf_set = build_may_read_from(curr);
		canprune = process_read(curr, rf_set);
		delete rf_set;
	} else
		ASSERT(rf_set == NULL);

	/* Add the action to lists if not the second part of a rmw */
	if (newly_explored) {
#ifdef COLLECT_STAT
		record_atomic_stats(curr);
#endif
		add_action_to_lists(curr, canprune);
	}

	if (curr->is_write())
		add_write_to_lists(curr);

	process_thread_action(curr);

	if (curr->is_write())
		process_write(curr);

	if (curr->is_write() && curr->get_type() != NONATOMIC_WRITE)
		write_plain_value(curr->get_location(), curr->get_access_size(), curr->get_write_value());

	if (curr->is_fence())
		process_fence(curr);

	if (curr->is_mutex_op())
		process_mutex(curr);

	if (trust && !trustSkip)
		trust->endAction(curr);

	return curr;
}

/** Close out a RMWR by converting previous RMWR into a RMW or READ. */
ModelAction * ModelExecution::process_rmw(ModelAction *act) {
	ModelAction *lastread = get_last_action(act->get_tid());
	lastread->process_rmw(act);
	if (act->is_rmw()) {
		mo_graph->addRMWEdge(lastread->get_reads_from(), lastread);
	}
	return lastread;
}

/* A write that collectActions marked ready to free (READY_FREE) is still
 * a write until it is deleted: for an RMW, its reads_from (shared with the
 * RMW's read part) may already be deleted, so it must not be taken for a
 * read. */
static inline bool is_write_or_freed(const ModelAction *act)
{
	return act->is_write() || act->is_free();
}

/**
 * @brief Updates the mo_graph with the constraints imposed from the current
 * read.
 *
 * Basic idea is the following: Go through each other thread and find
 * the last action that happened before our read.  Two cases:
 *
 * -# The action is a write: that write must either occur before
 * the write we read from or be the write we read from.
 * -# The action is a read: the write that that action read from
 * must occur before the write we read from or be the same write.
 *
 * @param curr The current action. Must be a read.
 * @param rf The ModelAction or Promise that curr reads from. Must be a write.
 * @param check_only If true, then only check whether the current action satisfies
 *        read modification order or not, without modifiying priorset and canprune.
 *        False by default.
 * @return True if modification order edges were added; false otherwise
 */

bool ModelExecution::r_modification_order(ModelAction *curr, const ModelAction *rf,
																					SnapVector<ModelAction *> * priorset, bool * canprune)
{
	SnapVector<action_list_t> *thrd_lists = obj_thrd_map.get(curr->get_location());
	ASSERT(curr->is_read());

	/* Last SC fence in the current thread */
	ModelAction *last_sc_fence_local = get_last_seq_cst_fence(curr->get_tid(), NULL);

	int tid = curr->get_tid();

	/* Need to ensure thrd_lists is big enough because we have not added the curr actions yet.  */
	if ((int)thrd_lists->size() <= tid) {
		uint oldsize = thrd_lists->size();
		thrd_lists->resize(priv->next_thread_id);
		for(uint i = oldsize;i < priv->next_thread_id;i++)
			new (&(*thrd_lists)[i]) action_list_t();

		fixup_action_list(thrd_lists);
	}

	ModelAction *prev_same_thread = NULL;
	/* Iterate over all threads */
	for (unsigned int i = 0;i < thrd_lists->size();i++, tid = (((unsigned int)(tid+1)) == thrd_lists->size()) ? 0 : tid + 1) {
		/* Last SC fence in thread tid */
		ModelAction *last_sc_fence_thread_local = NULL;
		if (i != 0)
			last_sc_fence_thread_local = get_last_seq_cst_fence(int_to_id(tid), NULL);

		/* Last SC fence in thread tid, before last SC fence in current thread */
		ModelAction *last_sc_fence_thread_before = NULL;
		if (last_sc_fence_local)
			last_sc_fence_thread_before = get_last_seq_cst_fence(int_to_id(tid), last_sc_fence_local);

		//Only need to iterate if either hb has changed for thread in question or SC fence after last operation...
		if (prev_same_thread != NULL &&
				(prev_same_thread->get_cv()->getClock(tid) == curr->get_cv()->getClock(tid)) &&
				(last_sc_fence_thread_local == NULL || *last_sc_fence_thread_local < *prev_same_thread)) {
			continue;
		}

		/* Iterate over actions in thread, starting from most recent */
		action_list_t *list = &(*thrd_lists)[tid];
		sllnode<ModelAction *> * rit;
		for (rit = list->end();rit != NULL;rit=rit->getPrev()) {
			ModelAction *act = rit->getVal();

			/* Skip curr */
			if (act == curr)
				continue;
			/* Don't want to add reflexive edges on 'rf' */
			if (act->equals(rf)) {
				if (act->happens_before(curr))
					break;
				else
					continue;
			}

			if (is_write_or_freed(act)) {
				/* C++, Section 29.3 statement 5 */
				if (curr->is_seqcst() && last_sc_fence_thread_local &&
						*act < *last_sc_fence_thread_local) {
					if (mo_graph->wouldCycle(rf, act))
						return false;
					priorset->push_back(act);
					break;
				}
				/* C++, Section 29.3 statement 4 */
				else if (act->is_seqcst() && last_sc_fence_local &&
								 *act < *last_sc_fence_local) {
					if (mo_graph->wouldCycle(rf, act))
						return false;
					priorset->push_back(act);
					break;
				}
				/* C++, Section 29.3 statement 6 */
				else if (last_sc_fence_thread_before &&
								 *act < *last_sc_fence_thread_before) {
					if (mo_graph->wouldCycle(rf, act))
						return false;
					priorset->push_back(act);
					break;
				}
			}

			/*
			 * Include at most one act per-thread that "happens
			 * before" curr
			 */
			if (act->happens_before(curr)) {
				if (i==0) {
					if (last_sc_fence_local == NULL ||
							(*last_sc_fence_local < *act)) {
						prev_same_thread = act;
					}
				}
				if (is_write_or_freed(act)) {
					if (mo_graph->wouldCycle(rf, act))
						return false;
					priorset->push_back(act);
				} else {
					ModelAction *prevrf = act->get_reads_from();
					if (!prevrf->equals(rf)) {
						if (mo_graph->wouldCycle(rf, prevrf))
							return false;
						priorset->push_back(prevrf);
					} else {
						if (act->get_tid() == curr->get_tid()) {
							//Can prune curr from obj list
							*canprune = true;
						}
					}
				}
				break;
			}
		}
	}
	return true;
}

/**
 * Updates the mo_graph with the constraints imposed from the current write.
 *
 * Basic idea is the following: Go through each other thread and find
 * the lastest action that happened before our write.  Two cases:
 *
 * (1) The action is a write => that write must occur before
 * the current write
 *
 * (2) The action is a read => the write that that action read from
 * must occur before the current write.
 *
 * This method also handles two other issues:
 *
 * (I) Sequential Consistency: Making sure that if the current write is
 * seq_cst, that it occurs after the previous seq_cst write.
 *
 * (II) Sending the write back to non-synchronizing reads.
 *
 * @param curr The current action. Must be a write.
 * @param send_fv A vector for stashing reads to which we may pass our future
 * value. If NULL, then don't record any future values.
 * @return True if modification order edges were added; false otherwise
 */
void ModelExecution::w_modification_order(ModelAction *curr)
{
	SnapVector<action_list_t> *thrd_lists = obj_thrd_map.get(curr->get_location());
	unsigned int i;
	ASSERT(curr->is_write());

	SnapList<ModelAction *> edgeset;

	if (curr->is_seqcst()) {
		/* We have to at least see the last sequentially consistent write,
		         so we are initialized. */
		ModelAction *last_seq_cst = get_last_seq_cst_write(curr);
		if (last_seq_cst != NULL) {
			edgeset.push_back(last_seq_cst);
		}
		//update map for next query
		obj_last_sc_map.put(curr->get_location(), curr);
	}

	/* Last SC fence in the current thread */
	ModelAction *last_sc_fence_local = get_last_seq_cst_fence(curr->get_tid(), NULL);

	/* Iterate over all threads */
	for (i = 0;i < thrd_lists->size();i++) {
		/* Last SC fence in thread i, before last SC fence in current thread */
		ModelAction *last_sc_fence_thread_before = NULL;
		if (last_sc_fence_local && int_to_id((int)i) != curr->get_tid())
			last_sc_fence_thread_before = get_last_seq_cst_fence(int_to_id(i), last_sc_fence_local);

		/* Iterate over actions in thread, starting from most recent */
		action_list_t *list = &(*thrd_lists)[i];
		sllnode<ModelAction*>* rit;
		for (rit = list->end();rit != NULL;rit=rit->getPrev()) {
			ModelAction *act = rit->getVal();
			if (act == curr) {
				/*
				 * 1) If RMW and it actually read from something, then we
				 * already have all relevant edges, so just skip to next
				 * thread.
				 *
				 * 2) If RMW and it didn't read from anything, we should
				 * whatever edge we can get to speed up convergence.
				 *
				 * 3) If normal write, we need to look at earlier actions, so
				 * continue processing list.
				 */
				if (curr->is_rmw()) {
					if (curr->get_reads_from() != NULL)
						break;
					else
						continue;
				} else
					continue;
			}

			/* C++, Section 29.3 statement 7 */
			if (last_sc_fence_thread_before && is_write_or_freed(act) &&
					*act < *last_sc_fence_thread_before) {
				edgeset.push_back(act);
				break;
			}

			/*
			 * Include at most one act per-thread that "happens
			 * before" curr
			 */
			if (act->happens_before(curr)) {
				/*
				 * Note: if act is RMW, just add edge:
				 *   act --mo--> curr
				 * The following edge should be handled elsewhere:
				 *   readfrom(act) --mo--> act
				 */
				if (is_write_or_freed(act))
					edgeset.push_back(act);
				else if (act->is_read()) {
					//if previous read accessed a null, just keep going
					edgeset.push_back(act->get_reads_from());
				}
				break;
			}
		}
	}
	if (params->verbose >= 4) {
		model_print("w_mo: write seq %u tid %d <-", (unsigned)curr->get_seq_number(), id_to_int(curr->get_tid()));
		for (sllnode<ModelAction*> *it = edgeset.begin();it != NULL;it = it->getNext())
			model_print(" (seq %u tid %d type %d)", (unsigned)it->getVal()->get_seq_number(), id_to_int(it->getVal()->get_tid()), it->getVal()->get_type());
		model_print("\n");
	}
	mo_graph->addEdges(&edgeset, curr);

}

/**
 * Computes the clock vector that happens before propagates from this write.
 *
 * @param rf The action that might be part of a release sequence. Must be a
 * write.
 * @return ClockVector of happens before relation.
 */

ClockVector * ModelExecution::get_hb_from_write(ModelAction *rf) const {
	SnapVector<ModelAction *> * processset = NULL;
	for ( ;rf != NULL;rf = rf->get_reads_from()) {
		ASSERT(rf->is_write());
		if (!rf->is_rmw() || (rf->is_acquire() && rf->is_release()) || rf->get_rfcv() != NULL)
			break;
		if (processset == NULL)
			processset = new SnapVector<ModelAction *>();
		processset->push_back(rf);
	}

	int i = (processset == NULL) ? 0 : processset->size();

	ClockVector * vec = NULL;
	while(true) {
		if (rf->get_rfcv() != NULL) {
			vec = rf->get_rfcv();
		} else if (rf->is_acquire() && rf->is_release()) {
			vec = rf->get_cv();
		} else if (rf->is_release() && !rf->is_rmw()) {
			vec = rf->get_cv();
		} else if (rf->is_release()) {
			//have rmw that is release and doesn't have a rfcv
			(vec = new ClockVector(vec, NULL))->merge(rf->get_cv());
			rf->set_rfcv(vec);
		} else {
			//operation that isn't release
			if (rf->get_last_fence_release()) {
				if (vec == NULL)
					vec = new ClockVector(rf->get_last_fence_release()->get_cv(), NULL);
				else
					(vec=new ClockVector(vec, NULL))->merge(rf->get_last_fence_release()->get_cv());
			} else {
				if (vec == NULL) {
					if (rf->is_rmw()) {
						vec = new ClockVector(NULL, NULL);
					}
				} else {
					vec = new ClockVector(vec, NULL);
				}
			}
			rf->set_rfcv(vec);
		}
		i--;
		if (i >= 0) {
			rf = (*processset)[i];
		} else
			break;
	}
	if (processset != NULL)
		delete processset;
	return vec;
}

/**
 * Performs various bookkeeping operations for the current ModelAction. For
 * instance, adds action to the per-object, per-thread action vector and to the
 * action trace list of all thread actions.
 *
 * @param act is the ModelAction to add.
 */
void ModelExecution::add_action_to_lists(ModelAction *act, bool canprune)
{
	int tid = id_to_int(act->get_tid());
	if ((act->is_fence() && act->is_seqcst()) || act->is_unlock()) {
		simple_action_list_t *list = get_safe_ptr_action(&obj_map, act->get_location());
		act->setActionRef(list->add_back(act));
	}

	// Update action trace, a total order of all actions
	action_trace.addAction(act);


	// Update obj_thrd_map, a per location, per thread, order of actions
	SnapVector<action_list_t> *vec = get_safe_ptr_vect_action(&obj_thrd_map, act->get_location());
	if ((int)vec->size() <= tid) {
		uint oldsize = vec->size();
		vec->resize(priv->next_thread_id);
		for(uint i = oldsize;i < priv->next_thread_id;i++)
			new (&(*vec)[i]) action_list_t();

		fixup_action_list(vec);
	}
	if (!canprune && (act->is_read() || act->is_write()))
		(*vec)[tid].addAction(act);

	// Update thrd_last_action, the last action taken by each thread
	if ((int)thrd_last_action.size() <= tid)
		thrd_last_action.resize(get_num_threads());
	thrd_last_action[tid] = act;

	// Update thrd_last_fence_release, the last release fence taken by each thread
	if (act->is_fence() && act->is_release()) {
		if ((int)thrd_last_fence_release.size() <= tid)
			thrd_last_fence_release.resize(get_num_threads());
		thrd_last_fence_release[tid] = act;
	}

	if (act->is_wait()) {
		void *mutex_loc = (void *) act->get_value();
		act->setActionRef(get_safe_ptr_action(&obj_map, mutex_loc)->add_back(act));
	}
}

void insertIntoActionList(action_list_t *list, ModelAction *act) {
	list->addAction(act);
}

void insertIntoActionListAndSetCV(action_list_t *list, ModelAction *act, const ModelAction *parent) {
	act->create_cv(parent);
	list->addAction(act);
}

/**
 * Performs various bookkeeping operations for a normal write.  The
 * complication is that we are typically inserting a normal write
 * lazily, so we need to insert it into the middle of lists.
 *
 * @param act is the ModelAction to add.
 */

void ModelExecution::add_normal_write_to_lists(ModelAction *act, const ModelAction *parent)
{
	int tid = id_to_int(act->get_tid());
	/* The plain store happened after parent in its thread: give it the
	 * thread's clock vector at that point, so writes that happen before it
	 * are ordered before it in modification order (w_modification_order)
	 * and reads it happens before cannot read them instead (coherence). */
	insertIntoActionListAndSetCV(&action_trace, act, parent);

	// Update obj_thrd_map, a per location, per thread, order of actions
	SnapVector<action_list_t> *vec = get_safe_ptr_vect_action(&obj_thrd_map, act->get_location());
	if (tid >= (int)vec->size()) {
		uint oldsize =vec->size();
		vec->resize(priv->next_thread_id);
		for(uint i=oldsize;i<priv->next_thread_id;i++)
			new (&(*vec)[i]) action_list_t();

		fixup_action_list(vec);
	}
	insertIntoActionList(&(*vec)[tid],act);

	ModelAction * lastact = thrd_last_action[tid];
	// Update thrd_last_action, the last action taken by each thrad
	if (lastact == NULL || lastact->get_seq_number() == act->get_seq_number())
		thrd_last_action[tid] = act;
}


void ModelExecution::add_write_to_lists(ModelAction *write) {
	SnapVector<simple_action_list_t> *vec = get_safe_ptr_vect_action(&obj_wr_thrd_map, write->get_location());
	int tid = id_to_int(write->get_tid());
	if (tid >= (int)vec->size()) {
		uint oldsize =vec->size();
		vec->resize(priv->next_thread_id);
		for(uint i=oldsize;i<priv->next_thread_id;i++)
			new (&(*vec)[i]) simple_action_list_t();
	}
	write->setActionRef((*vec)[tid].add_back(write));
}

/**
 * @brief Get the last action performed by a particular Thread
 * @param tid The thread ID of the Thread in question
 * @return The last action in the thread
 */
ModelAction * ModelExecution::get_last_action(thread_id_t tid) const
{
	int threadid = id_to_int(tid);
	if (threadid < (int)thrd_last_action.size())
		return thrd_last_action[id_to_int(tid)];
	else
		return NULL;
}

/**
 * @brief Get the last fence release performed by a particular Thread
 * @param tid The thread ID of the Thread in question
 * @return The last fence release in the thread, if one exists; NULL otherwise
 */
ModelAction * ModelExecution::get_last_fence_release(thread_id_t tid) const
{
	int threadid = id_to_int(tid);
	if (threadid < (int)thrd_last_fence_release.size())
		return thrd_last_fence_release[id_to_int(tid)];
	else
		return NULL;
}

/**
 * Gets the last memory_order_seq_cst write (in the total global sequence)
 * performed on a particular object (i.e., memory location), not including the
 * current action.
 * @param curr The current ModelAction; also denotes the object location to
 * check
 * @return The last seq_cst write
 */
ModelAction * ModelExecution::get_last_seq_cst_write(ModelAction *curr) const
{
	if (trust)
		return NULL;	/* TruSt mode checks SC exactly (sccheck.cc) */
	void *location = curr->get_location();
	return obj_last_sc_map.get(location);
}

/**
 * Gets the last memory_order_seq_cst fence (in the total global sequence)
 * performed in a particular thread, prior to a particular fence.
 * @param tid The ID of the thread to check
 * @param before_fence The fence from which to begin the search; if NULL, then
 * search for the most recent fence in the thread.
 * @return The last prior seq_cst fence in the thread, if exists; otherwise, NULL
 */
ModelAction * ModelExecution::get_last_seq_cst_fence(thread_id_t tid, const ModelAction *before_fence) const
{
	if (trust)
		return NULL;	/* TruSt mode checks SC exactly (sccheck.cc) */
	/* All fences should have location FENCE_LOCATION */
	simple_action_list_t *list = obj_map.get(FENCE_LOCATION);

	if (!list)
		return NULL;

	sllnode<ModelAction*>* rit = list->end();

	if (before_fence) {
		for (;rit != NULL;rit=rit->getPrev())
			if (rit->getVal() == before_fence)
				break;

		ASSERT(rit->getVal() == before_fence);
		rit=rit->getPrev();
	}

	for (;rit != NULL;rit=rit->getPrev()) {
		ModelAction *act = rit->getVal();
		if (act->is_fence() && (tid == act->get_tid()) && act->is_seqcst())
			return act;
	}
	return NULL;
}

/**
 * Gets the last unlock operation performed on a particular mutex (i.e., memory
 * location). This function identifies the mutex according to the current
 * action, which is presumed to perform on the same mutex.
 * @param curr The current ModelAction; also denotes the object location to
 * check
 * @return The last unlock operation
 */
ModelAction * ModelExecution::get_last_unlock(ModelAction *curr) const
{
	void *location = curr->get_location();

	simple_action_list_t *list = obj_map.get(location);
	if (list == NULL)
		return NULL;

	/* Find: max({i in dom(S) | isUnlock(t_i) && samevar(t_i, t)}) */
	sllnode<ModelAction*>* rit;
	for (rit = list->end();rit != NULL;rit=rit->getPrev())
		if (rit->getVal()->is_unlock() || rit->getVal()->is_wait())
			return rit->getVal();
	return NULL;
}

ModelAction * ModelExecution::get_parent_action(thread_id_t tid) const
{
	ModelAction *parent = get_last_action(tid);
	if (!parent)
		parent = get_thread(tid)->get_creation();
	return parent;
}

/**
 * Returns the clock vector for a given thread.
 * @param tid The thread whose clock vector we want
 * @return Desired clock vector
 */
ClockVector * ModelExecution::get_cv(thread_id_t tid) const
{
	ModelAction *firstaction=get_parent_action(tid);
	return firstaction != NULL ? firstaction->get_cv() : NULL;
}

bool valequals(uint64_t val1, uint64_t val2, int size) {
	switch(size) {
	case 1:
		return ((uint8_t)val1) == ((uint8_t)val2);
	case 2:
		return ((uint16_t)val1) == ((uint16_t)val2);
	case 4:
		return ((uint32_t)val1) == ((uint32_t)val2);
	case 8:
		return val1==val2;
	default:
		ASSERT(0);
		return false;
	}
}

/**
 * Build up an initial set of all past writes that this 'read' action may read
 * from, as well as any previously-observed future values that must still be valid.
 *
 * @param curr is the current ModelAction that we are exploring; it must be a
 * 'read' operation.
 */
SnapVector<ModelAction *> *  ModelExecution::build_may_read_from(ModelAction *curr)
{
	SnapVector<simple_action_list_t> *thrd_lists = obj_wr_thrd_map.get(curr->get_location());
	unsigned int i;
	ASSERT(curr->is_read());

	ModelAction *last_sc_write = NULL;

	/* a CAS's read may be seq_cst under its success or failure order */
	memory_order origmo = curr->get_mo();
	bool maybe_sc = curr->is_seqcst();
	if (curr->is_rmwrcas()) {
		curr->set_mo(curr->get_original_mo());
		maybe_sc = maybe_sc || curr->is_seqcst();
		curr->set_mo(origmo);
	}
	if (maybe_sc)
		last_sc_write = get_last_seq_cst_write(curr);

	SnapVector<ModelAction *> * rf_set = new SnapVector<ModelAction *>();

	/* Iterate over all threads */
	if (thrd_lists != NULL)
		for (i = 0;i < thrd_lists->size();i++) {
			/* Iterate over actions in thread, starting from most recent */
			simple_action_list_t *list = &(*thrd_lists)[i];
			sllnode<ModelAction *> * rit;
			for (rit = list->end();rit != NULL;rit=rit->getPrev()) {
				ModelAction *act = rit->getVal();

				if (act == curr)
					continue;

				/* Don't consider more than one seq_cst write if we are a seq_cst read. */
				bool allow_read = true;
				curr->set_cas_read_mo(act->get_write_value());

				if (!trust && curr->is_seqcst() && (act->is_seqcst() || (last_sc_write != NULL && act->happens_before(last_sc_write))) && act != last_sc_write)
					allow_read = false;

				/* Need to check whether we will have two RMW reading from the same value */
				if (curr->is_rmwr() && !trust) {
					/* It is okay if we have a failing CAS */
					if (!curr->is_rmwrcas() ||
							valequals(curr->get_value(), act->get_value(), curr->getSize())) {
						//Need to make sure we aren't the second RMW
						CycleNode * node = mo_graph->getNode_noCreate(act);
						if (node != NULL && node->getRMW() != NULL) {
							//we are the second RMW
							allow_read = false;
						}
					}
				}

				if (allow_read) {
					/* Only add feasible reads */
					rf_set->push_back(act);
				}

				/* Include at most one act per-thread that "happens before" curr */
				if (act->happens_before(curr))
					break;
			}
		}
	curr->set_mo(origmo);

	if (DBG_ENABLED()) {
		model_print("Reached read action:\n");
		curr->print();
		model_print("End printing read_from_past\n");
	}
	return rf_set;
}

static void print_list(action_list_t *list)
{
	sllnode<ModelAction*> *it;

	model_print("------------------------------------------------------------------------------------\n");
	model_print("#    t    Action type     MO       Location         Value               Rf  CV\n");
	model_print("------------------------------------------------------------------------------------\n");

	unsigned int hash = 0;

	for (it = list->begin();it != NULL;it=it->getNext()) {
		const ModelAction *act = it->getVal();
		if (act->get_seq_number() > 0)
			act->print();
		hash = hash^(hash<<3)^(it->getVal()->hash());
	}
	model_print("HASH %u\n", hash);
	model_print("------------------------------------------------------------------------------------\n");
}

#if SUPPORT_MOD_ORDER_DUMP
void ModelExecution::dumpGraph(char *filename)
{
	char buffer[200];
	sprintf(buffer, "%s.dot", filename);
	FILE *file = fopen(buffer, "w");
	fprintf(file, "digraph %s {\n", filename);
	mo_graph->dumpNodes(file);
	ModelAction **thread_array = (ModelAction **)model_calloc(1, sizeof(ModelAction *) * get_num_threads());

	for (sllnode<ModelAction*>* it = action_trace.begin();it != NULL;it=it->getNext()) {
		ModelAction *act = it->getVal();
		if (act->is_read()) {
			mo_graph->dot_print_node(file, act);
			mo_graph->dot_print_edge(file,
															 act->get_reads_from(),
															 act,
															 "label=\"rf\", color=red, weight=2");
		}
		if (thread_array[act->get_tid()]) {
			mo_graph->dot_print_edge(file,
															 thread_array[id_to_int(act->get_tid())],
															 act,
															 "label=\"sb\", color=blue, weight=400");
		}

		thread_array[act->get_tid()] = act;
	}
	fprintf(file, "}\n");
	model_free(thread_array);
	fclose(file);
}
#endif

/** @brief Prints an execution trace summary. */
void ModelExecution::print_summary()
{
#if SUPPORT_MOD_ORDER_DUMP
	char buffername[100];
	sprintf(buffername, "exec%04u", get_execution_number());
	mo_graph->dumpGraphToFile(buffername);
	sprintf(buffername, "graph%04u", get_execution_number());
	dumpGraph(buffername);
#endif

	model_print("Execution trace %d:", get_execution_number());
	if (scheduler->all_threads_sleeping())
		model_print(" SLEEP-SET REDUNDANT");
	if (have_bug_reports())
		model_print(" DETECTED BUG(S)");

	model_print("\n");

	print_list(&action_trace);
	model_print("\n");

}

void ModelExecution::print_tail()
{
	model_print("Execution trace %d:\n", get_execution_number());

	sllnode<ModelAction*> *it;

	model_print("------------------------------------------------------------------------------------\n");
	model_print("#    t    Action type     MO       Location         Value               Rf  CV\n");
	model_print("------------------------------------------------------------------------------------\n");

	unsigned int hash = 0;

	int length = 25;
	int counter = 0;
	SnapList<ModelAction *> list;
	for (it = action_trace.end();it != NULL;it = it->getPrev()) {
		if (counter > length)
			break;

		ModelAction * act = it->getVal();
		list.push_front(act);
		counter++;
	}

	for (it = list.begin();it != NULL;it=it->getNext()) {
		const ModelAction *act = it->getVal();
		if (act->get_seq_number() > 0)
			act->print();
		hash = hash^(hash<<3)^(it->getVal()->hash());
	}
	model_print("HASH %u\n", hash);
	model_print("------------------------------------------------------------------------------------\n");
}

/**
 * Add a Thread to the system for the first time. Should only be called once
 * per thread.
 * @param t The Thread to add
 */
void ModelExecution::add_thread(Thread *t)
{
	unsigned int i = id_to_int(t->get_id());
	if (i >= thread_map.size())
		thread_map.resize(i + 1);
	thread_map[i] = t;
	if (!t->is_model_thread())
		scheduler->add_thread(t);
}

/**
 * @brief Get a Thread reference by its ID
 * @param tid The Thread's ID
 * @return A Thread reference
 */
Thread * ModelExecution::get_thread(thread_id_t tid) const
{
	unsigned int i = id_to_int(tid);
	if (i < thread_map.size())
		return thread_map[i];
	return NULL;
}

/**
 * @brief Get a reference to the Thread in which a ModelAction was executed
 * @param act The ModelAction
 * @return A Thread reference
 */
Thread * ModelExecution::get_thread(const ModelAction *act) const
{
	return get_thread(act->get_tid());
}

/**
 * @brief Get a Thread reference by its pthread ID
 * @param index The pthread's ID
 * @return A Thread reference
 */
Thread * ModelExecution::get_pthread(pthread_t pid) {
	// pid 1 is reserved for the main thread, pthread ids should start from 2
	if (pid == 1)
		return get_thread(pid);

	union {
		pthread_t p;
		uint32_t v;
	} x;
	x.p = pid;
	uint32_t thread_id = x.v;

	if (thread_id < pthread_counter && thread_id < pthread_map.size())
		return pthread_map[thread_id];
	else
		return NULL;
}

/**
 * @brief Check if a Thread is currently enabled
 * @param t The Thread to check
 * @return True if the Thread is currently enabled
 */
bool ModelExecution::is_enabled(Thread *t) const
{
	return scheduler->is_enabled(t);
}

/**
 * @brief Check if a Thread is currently enabled
 * @param tid The ID of the Thread to check
 * @return True if the Thread is currently enabled
 */
bool ModelExecution::is_enabled(thread_id_t tid) const
{
	return scheduler->is_enabled(tid);
}

/**
 * @brief Select the next thread to execute based on the curren action
 *
 * RMW actions occur in two parts, and we cannot split them. And THREAD_CREATE
 * actions should be followed by the execution of their child thread. In either
 * case, the current action should determine the next thread schedule.
 *
 * @param curr The current action
 * @return The next thread to run, if the current action will determine this
 * selection; otherwise NULL
 */
Thread * ModelExecution::action_select_next_thread(const ModelAction *curr) const
{
	/* Do not split atomic RMW */
	if (curr->is_rmwr())
		return get_thread(curr);
	if (trust)
		return NULL;	/* the TruSt driver orders everything else */
	/* Follow CREATE with the created thread */
	/* which is not needed, because model.cc takes care of this */
	if (curr->get_type() == THREAD_CREATE)
		return curr->get_thread_operand();
	if (curr->get_type() == PTHREAD_CREATE) {
		return curr->get_thread_operand();
	}
	return NULL;
}

/**
 * Takes the next step in the execution, if possible.
 * @param curr The current step to take
 * @return Returns the next Thread to run, if any; NULL if this execution
 * should terminate
 */
Thread * ModelExecution::take_step(ModelAction *curr)
{
	Thread *curr_thrd = get_thread(curr);
	ASSERT(curr_thrd->get_state() == THREAD_READY);

	ASSERT(check_action_enabled(curr));	/* May have side effects? */
	curr = check_current_action(curr);
	ASSERT(curr);

	/* Process this action in ModelHistory for records */
	if (curr_thrd->is_blocked() || curr_thrd->is_complete())
		scheduler->remove_thread(curr_thrd);

	return action_select_next_thread(curr);
}

/** This method removes references to an Action before we delete it. */

void ModelExecution::removeAction(ModelAction *act) {
	{
		action_trace.removeAction(act);
	}
	{
		/* absent, or of the location's next life, if forget_range
		 * dropped the location's state */
		SnapVector<action_list_t> *vec = obj_thrd_map.get(act->get_location());
		if (vec != NULL && id_to_int(act->get_tid()) < (int)vec->size())
			(*vec)[act->get_tid()].removeAction(act);
	}
	if ((act->is_fence() && act->is_seqcst()) || act->is_unlock()) {
		sllnode<ModelAction *> * listref = act->getActionRef();
		if (listref != NULL) {
			simple_action_list_t *list = get_safe_ptr_action(&obj_map, act->get_location());
			list->erase(listref);
		}
	} else if (act->is_wait()) {
		sllnode<ModelAction *> * listref = act->getActionRef();
		if (listref != NULL) {
			void *mutex_loc = (void *) act->get_value();
			get_safe_ptr_action(&obj_map, mutex_loc)->erase(listref);
		}
	} else if (act->is_free()) {
		sllnode<ModelAction *> * listref = act->getActionRef();
		if (listref != NULL) {
			SnapVector<simple_action_list_t> *vec = get_safe_ptr_vect_action(&obj_wr_thrd_map, act->get_location());
			(*vec)[act->get_tid()].erase(listref);
		}

		//Clear it from last_sc_map
		if (obj_last_sc_map.get(act->get_location()) == act) {
			obj_last_sc_map.remove(act->get_location());
		}

		//Remove from Cyclegraph
		mo_graph->freeAction(act);
	}
}

/** Computes clock vector that all running threads have already synchronized to.  */

ClockVector * ModelExecution::computeMinimalCV() {
	ClockVector *cvmin = NULL;
	//Thread 0 isn't a real thread, so skip it..
	for(unsigned int i = 1;i < thread_map.size();i++) {
		Thread * t = thread_map[i];
		if (t->is_complete())
			continue;
		thread_id_t tid = int_to_id(i);
		ClockVector * cv = get_cv(tid);
		if (cvmin == NULL)
			cvmin = new ClockVector(cv, NULL);
		else
			cvmin->minmerge(cv);
	}
	return cvmin;
}


/** Sometimes we need to remove an action that is the most recent in the thread.  This happens if it is mo before action in other threads.  In that case we need to create a replacement latest ModelAction */

void ModelExecution::fixupLastAct(ModelAction *act) {
	ModelAction *newact = new ModelAction(ATOMIC_NOP, std::memory_order_seq_cst, NULL, VALUE_NONE, get_thread(act->get_tid()));
	newact->set_seq_number(get_next_seq_num());
	newact->create_cv(act);
	newact->set_last_fence_release(act->get_last_fence_release());
	add_action_to_lists(newact, false);
}

/** Compute which actions to free.  */

int ModelExecution::collectActions() {
	if (priv->used_sequence_numbers < params->traceminsize)
		return 0;
	/* A thread between the read and the write part of an RMW: its read
	 * (the thread's last action) and the write it read from must survive
	 * until process_rmw completes the RMW, but the read looks like an
	 * ordinary read here (and with -r its write may be freed).  Collect
	 * once no RMW is half done. */
	for (unsigned int i = 0;i < thrd_last_action.size();i++)
		if (thrd_last_action[i] != NULL && thrd_last_action[i]->is_rmwr())
			return -1;
	unsigned int trace_before = action_trace.size();

	//Compute minimal clock vector for all live threads
	ClockVector *cvmin = computeMinimalCV();
	SnapVector<CycleNode *> * queue = new SnapVector<CycleNode *>();
	modelclock_t maxtofree = priv->used_sequence_numbers - params->traceminsize;

	//Next walk action trace...  When we hit an action, see if it is
	//invisible (e.g., earlier than the first before the minimum
	//clock for the thread...  if so erase it and all previous
	//actions in cyclegraph
	sllnode<ModelAction*> * it;
	for (it = action_trace.begin();it != NULL;it=it->getNext()) {
		ModelAction *act = it->getVal();
		modelclock_t actseq = act->get_seq_number();

		//See if we are done
		if (actseq > maxtofree)
			break;

		thread_id_t act_tid = act->get_tid();
		modelclock_t tid_clock = cvmin->getClock(act_tid);

		//Free if it is invisible or we have set a flag to remove visible actions.
		if (actseq <= tid_clock || params->removevisible) {
			ModelAction * write;
			if (act->is_write()) {
				write = act;
			} else if (act->is_read()) {
				write = act->get_reads_from();
			} else
				continue;

			//Mark everything earlier in MO graph to be freed
			CycleNode * cn = mo_graph->getNode_noCreate(write);
			if (cn != NULL) {
				queue->push_back(cn);
				while(!queue->empty()) {
					CycleNode * node = queue->back();
					queue->pop_back();
					for(unsigned int i=0;i<node->getNumInEdges();i++) {
						CycleNode * prevnode = node->getInEdge(i);
						ModelAction * prevact = prevnode->getAction();
						if (prevact->get_type() != READY_FREE) {
							prevact->set_free();
							queue->push_back(prevnode);
						}
					}
				}
			}
		}
	}

	//We may need to remove read actions in the window we don't delete to preserve correctness.

	for (sllnode<ModelAction*> * it2 = action_trace.end();it2 != it;) {
		ModelAction *act = it2->getVal();
		//Do iteration early in case we delete the act
		it2=it2->getPrev();
		/* a finished thread's last action too: joining the thread
		 * synchronizes with it (thrd_last_action) */
		bool islastact = act == get_last_action(act->get_tid());

		if (act->is_read()) {
			if (act->get_reads_from()->is_free()) {
				if (act->is_rmw()) {
					//Weaken a RMW from a freed store to a write
					act->set_type(ATOMIC_WRITE);
				} else {
					removeAction(act);
					if (islastact) {
						fixupLastAct(act);
					}

					delete act;
					continue;
				}
			}
		}
		//If we don't delete the action, we should remove references to release fences

		const ModelAction *rel_fence =act->get_last_fence_release();
		if (rel_fence != NULL) {
			modelclock_t relfenceseq = rel_fence->get_seq_number();
			thread_id_t relfence_tid = rel_fence->get_tid();
			modelclock_t tid_clock = cvmin->getClock(relfence_tid);
			//Remove references to irrelevant release fences
			if (relfenceseq <= tid_clock)
				act->set_last_fence_release(NULL);
		}
	}
	//Now we are in the window of old actions that we remove if possible
	for (;it != NULL;) {
		ModelAction *act = it->getVal();
		//Do iteration early since we may delete node...
		it=it->getPrev();
		bool islastact = act == get_last_action(act->get_tid());

		if (act->is_read()) {
			if (act->get_reads_from()->is_free()) {
				if (act->is_rmw()) {
					act->set_type(ATOMIC_WRITE);
				} else {
					removeAction(act);
					if (islastact) {
						fixupLastAct(act);
					}
					delete act;
					continue;
				}
			}
		} else if (act->is_free()) {
			removeAction(act);
			if (islastact) {
				fixupLastAct(act);
			}
			delete act;
			continue;
		} else if (act->is_write()) {
			//Do nothing with write that hasn't been marked to be freed
		} else if (islastact) {
			//Keep the last action for non-read/write actions
		} else if (act->is_fence()) {
			//Note that acquire fences can always be safely
			//removed, but could incur extra overheads in
			//traversals.  Removing them before the cvmin seems
			//like a good compromise.

			//Release fences before the cvmin don't do anything
			//because everyone has already synchronized.

			//Sequentially fences before cvmin are redundant
			//because happens-before will enforce same
			//orderings.

			modelclock_t actseq = act->get_seq_number();
			thread_id_t act_tid = act->get_tid();
			modelclock_t tid_clock = cvmin->getClock(act_tid);
			if (actseq <= tid_clock) {
				removeAction(act);
				// Remove reference to act from thrd_last_fence_release
				int thread_id = id_to_int( act->get_tid() );
				if (thrd_last_fence_release[thread_id] == act) {
					thrd_last_fence_release[thread_id] = NULL;
				}
				delete act;
				continue;
			}
		} else {
			//need to deal with lock, annotation, wait, notify, thread create, start, join, yield, finish, nops
			//lock, notify thread create, thread finish, yield, finish are dead as soon as they are in the trace
			//need to keep most recent unlock/wait for each lock
			if(act->is_unlock() || act->is_wait()) {
				ModelAction * lastlock = get_last_unlock(act);
				if (lastlock != act) {
					removeAction(act);
					delete act;
					continue;
				}
			} else if (act->is_create()) {
				if (act->get_thread_operand()->is_complete()) {
					removeAction(act);
					delete act;
					continue;
				}
			} else {
				removeAction(act);
				delete act;
				continue;
			}
		}

		//If we don't delete the action, we should remove references to release fences
		const ModelAction *rel_fence =act->get_last_fence_release();
		if (rel_fence != NULL) {
			modelclock_t relfenceseq = rel_fence->get_seq_number();
			thread_id_t relfence_tid = rel_fence->get_tid();
			modelclock_t tid_clock = cvmin->getClock(relfence_tid);
			//Remove references to irrelevant release fences
			if (relfenceseq <= tid_clock)
				act->set_last_fence_release(NULL);
		}
	}

	delete cvmin;
	delete queue;
	return (int)(trace_before - action_trace.size());
}

Fuzzer * ModelExecution::getFuzzer() {
	return fuzzer;
}

/* Called when the program frees [p, p+n).  The allocator may hand the block
 * to another thread, and its next owner's first writes may be invisible
 * (allocator metadata, uninstrumented code), so the old write histories
 * must not be offered to its reads: drop them, then clear the race shadow
 * so that the next access converts the memory's current contents into an
 * initial store, as for memory never touched.  Both together: clearing
 * only the shadow leaves histories the next initial store conflicts with. */
/* Drop the model state of one location (see forget_range).  Its actions
 * stay in action_trace (a thread's last action may be among them, and a
 * read pruned from obj_thrd_map is reachable only from the trace), so
 * mark them for memory-bounded mode (-m): its writes become ready to free,
 * which makes collectActions remove them and every read of them, and no
 * action keeps a reference into the lists deleted here, which removeAction
 * would otherwise erase from (or index) the lists of the location's next
 * life. */
void ModelExecution::forget_location(const void *loc)
{
	if (obj_thrd_map.get(loc) == NULL && obj_wr_thrd_map.get(loc) == NULL &&
			obj_map.get(loc) == NULL && obj_last_sc_map.get(loc) == NULL)
		return;
	if (SnapVector<action_list_t> *vec = obj_thrd_map.remove(loc)) {
		for (unsigned int i = 0;i < vec->size();i++) {
			for (sllnode<ModelAction *> *it = (*vec)[i].begin();it != NULL;it = it->getNext()) {
				ModelAction *act = it->getVal();
				if (act->is_write())
					act->set_free();
			}
			(*vec)[i].clear();
		}
		delete vec;
	}
	if (SnapVector<simple_action_list_t> *vec = obj_wr_thrd_map.remove(loc)) {
		for (unsigned int i = 0;i < vec->size();i++) {
			for (sllnode<ModelAction *> *it = (*vec)[i].begin();it != NULL;it = it->getNext())
				it->getVal()->setActionRef(NULL);
			(*vec)[i].clear();
		}
		delete vec;
	}
	/* unlocks of a lock here, and waits that released it */
	if (simple_action_list_t *list = obj_map.remove(loc)) {
		for (sllnode<ModelAction *> *it = list->begin();it != NULL;it = it->getNext())
			it->getVal()->setActionRef(NULL);
		list->clear();
		delete list;
	}
	obj_last_sc_map.remove(loc);
	loc_width.remove(loc);
}

void ModelExecution::forget_range(const void *p, size_t n)
{
	uintptr_t a = (uintptr_t)p, end = a + n;
	/* Decide by the model's own maps, not by the shadow's atomic flag: a
	 * plain store after the last atomic access clears that flag but
	 * leaves the write history.  Every location with model state has a
	 * non-empty shadow (its first atomic access converts the plain
	 * contents and sets the flag), except locks and other synchronization
	 * objects, keyed by (aligned) address without a shadow access: look
	 * those up too in small blocks. */
	bool small = n <= 65536;
	uintptr_t x = a;
	while (x < end) {
		uintptr_t next = shadowNextTouched(x, end);
		if (small)
			for (uintptr_t y = (x + 3) & ~(uintptr_t)3;y < next;y += 4)
				forget_location((const void *)y);
		if (next < end)
			forget_location((const void *)next);
		x = next + 1;
	}
	/* mutexes and condition variables are keyed by their address: look
	 * each address up in a small block; in a large one (a reused thread
	 * stack is 8 MiB) scan the tables instead, collecting the keys first
	 * (removal moves entries) */
	if (n <= 65536) {
		for (uintptr_t x = (a + 7) & ~(uintptr_t)7;x < end;x += 8) {
			mutex_map.remove((pthread_mutex_t *)x);
			cond_map.remove((pthread_cond_t *)x);
		}
	} else {
		ModelVector<uintptr_t> keys;
		for (unsigned int i = 0;i < mutex_map.capacity;i++) {
			uintptr_t k = (uintptr_t)mutex_map.table[i].key;
			if (k >= a && k < end)
				keys.push_back(k);
		}
		for (unsigned int i = 0;i < cond_map.capacity;i++) {
			uintptr_t k = (uintptr_t)cond_map.table[i].key;
			if (k >= a && k < end)
				keys.push_back(k);
		}
		for (unsigned int i = 0;i < keys.size();i++) {
			mutex_map.remove((pthread_mutex_t *)keys[i]);
			cond_map.remove((pthread_cond_t *)keys[i]);
			/* their lock, unlock and wait actions */
			forget_location((const void *)keys[i]);
		}
	}
	resetShadowRange(p, n);
}

/* -g (TruSt) mode: is this blocked execution a real deadlock?
 *
 * A thread blocks on a failed assume: a mutex, condition-variable,
 * semaphore, futex, barrier, rwlock or pthread_once wait, or a spin-loop
 * iteration cut by spin-assume.  Such an execution is normally just an
 * unfinished one: exploration revisits a blocking read with a later write.
 * It is a real deadlock (GenMC's liveness violation) when no thread can
 * run and, for every blocked thread, the reads that decided the block all
 * read the final value: each read reads a write maximal in modification
 * order, and each read-modify-write among them is itself maximal.  So no
 * write will ever come, and retrying would see the same values forever.
 *
 * The reads that decided the block are those since the blocking site's
 * mark (mark_block_region): the primitive call, the current spin-loop
 * iteration, or, for a timed wait that blocked because it kept timing out
 * (BLOCK_TIMEOUT, -T), the whole retry loop since its first timeout.  An
 * access the thread's own later write to the location superseded (a
 * condition variable's word, rewritten by the next wait) is skipped; of
 * the thread's writes only the last to each location is checked, and must
 * be maximal itself.  Every other read counts, also one followed by a
 * newer read of the same location: a retry would redo the first read,
 * see the newer value and may behave differently (a pop loop whose load
 * of top is stale while its failed CAS saw the latest).  Not reported: a thread stopped by the program's own assume
 * (a filter, not a wait), a zero-net-effect loop, a block with no read to
 * check (a lock-only loop that read plain memory under the lock), and,
 * once main has returned, threads parked in a blocking primitive (idle
 * workers at exit; a spinning thread is still reported, as in GenMC). */
void ModelExecution::mark_block_region(int kind)
{
	/* called from the program's thread: no allocation here */
	Thread *t = thread_current();
	t->block_start = priv->used_sequence_numbers + 1;
	t->block_kind = kind;
}

uint64_t ModelExecution::get_block_region() const
{
	Thread *t = thread_current();
	return ((uint64_t)t->block_start << 2) | (uint64_t)(t->block_kind & 3);
}

void ModelExecution::set_block_region(uint64_t r)
{
	Thread *t = thread_current();
	t->block_start = (modelclock_t)(r >> 2);
	t->block_kind = (int)(r & 3);
}

/** Is w maximal in some linearization of mo, i.e. is no write to its
 *  location known to be mo-after it?  (Requiring every other write to be
 *  mo-before it missed non-termination when two writes are unordered,
 *  review round 2, finding 12.)  The edge order mo_graph holds is what
 *  coherence forces; an SC order could force more, which this ignores. */
static bool mo_maximal(CycleGraph *mo, SnapVector<simple_action_list_t> *lists, ModelAction *w)
{
	if (lists == NULL)
		return true;
	for (unsigned int j = 0;j < lists->size();j++)
		for (sllnode<ModelAction *> *n = (*lists)[j].begin();n != NULL;n = n->getNext()) {
			ModelAction *o = n->getVal();
			if (o != w && mo->checkReachable(w, o))
				return false;
		}
	return true;
}

ModelAction * ModelExecution::prev_write(ModelAction *w)
{
	SnapVector<simple_action_list_t> *lists = obj_wr_thrd_map.get(w->get_location());
	if (lists == NULL)
		return NULL;
	ModelAction *best = NULL;
	for (unsigned int t = 0;t < lists->size();t++)
		for (sllnode<ModelAction *> *n = (*lists)[t].end();n != NULL;n = n->getPrev()) {
			ModelAction *a = n->getVal();
			if (a != w && a->get_seq_number() < w->get_seq_number()) {
				if (best == NULL || a->get_seq_number() > best->get_seq_number())
					best = a;
				break;
			}
		}
	return best;
}

/** -g deadlock check for one blocked thread t: do the atomic accesses of
 *  its block region all see a write that is last in some linearization
 *  of mo, the same one for each location across the threads checked
 *  (seenLoc/seenW)?  Accesses superseded by the thread's own later write
 *  to the location are skipped.  *checked: the number of reads seen. */
bool ModelExecution::region_reads_latest(Thread *t, ModelVector<void *> &seenLoc,
		ModelVector<ModelAction *> &seenW, int *checked)
{
	modelclock_t start = t->block_start;
	thread_id_t tid = t->get_id();
	*checked = 0;
	ModelVector<void *> written;	/* locations with a later own write */
	for (sllnode<ModelAction *> *it = action_trace.end();it != NULL;it = it->getPrev()) {
		ModelAction *a = it->getVal();
		if (a->get_seq_number() < start)
			break;
		if (a->get_tid() != tid)
			continue;
		bool w = a->is_rmw() || a->get_type() == ATOMIC_WRITE;
		if (!w && !a->is_read())
			continue;
		void *loc = a->get_location();
		bool later = false;
		for (unsigned int k = 0;k < written.size() && !later;k++)
			later = written[k] == loc;
		if (later)
			continue;	/* superseded by the thread's own later write */
		if (w)
			written.push_back(loc);
		SnapVector<simple_action_list_t> *lists = obj_wr_thrd_map.get(loc);
		ModelAction *rf = w ? a : a->get_reads_from();
		if (rf == NULL || !mo_maximal(mo_graph, lists, rf))
			return false;
		unsigned int k = 0;
		while (k < seenLoc.size() && seenLoc[k] != loc)
			k++;
		if (k == seenLoc.size()) {
			seenLoc.push_back(loc);
			seenW.push_back(rf);
		} else if (seenW[k] != rf)
			return false;
		if (a->is_read())
			(*checked)++;
	}
	return true;
}

Thread * ModelExecution::resumable_timeout()
{
	ModelVector<void *> seenLoc;
	ModelVector<ModelAction *> seenW;
	for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
		Thread *t = get_thread(int_to_id(i));
		ModelAction *p = t->get_pending();
		if (t->is_complete() || p == NULL || p->get_type() != TIMEOUT_WAIT ||
				t->block_kind != BLOCK_TIMEOUT)
			continue;
		seenLoc.clear();
		seenW.clear();
		int checked;
		if (region_reads_latest(t, seenLoc, seenW, &checked) && trust->timeoutMayResume(t->get_id()))
			return t;
	}
	return NULL;
}

bool ModelExecution::blocked_is_deadlock()
{
	deadlock_by_timeouts = false;
	Thread *mainthr = get_num_threads() > MAIN_THREAD_ID ? get_thread(int_to_id(MAIN_THREAD_ID)) : NULL;
	bool mainReturned = mainthr && (mainthr->is_complete() ||
		(mainthr->get_pending() && mainthr->get_pending()->get_type() == THREAD_FINISH));
	bool someBlocked = false;
	/* the write each location's checked accesses see: one linearization
	 * of mo must make it last for every blocked thread */
	ModelVector<void *> seenLoc;
	ModelVector<ModelAction *> seenW;
	for (unsigned int i = MAIN_THREAD_ID;i < get_num_threads();i++) {
		Thread *t = get_thread(int_to_id(i));
		if (t->is_complete())
			continue;
		ModelAction *p = t->get_pending();
		if (p && p->get_type() == ZNE_WAIT)
			return false;
		if (!p || (p->get_type() != ASSUME_FAIL && p->get_type() != TIMEOUT_WAIT)) {
			/* main having returned, or a thread waiting for another one
			 * (join): fine if what it waits for is stuck too; a runnable
			 * thread means the execution was not over */
			if (t == mainthr && mainReturned)
				continue;
			if (p == NULL || check_action_enabled(p))
				return false;
			continue;
		}
		if (p->get_position() &&
				(!strcmp(p->get_position(), "assume") || !strcmp(p->get_position(), "__VERIFIER_assume")))
			return false;
		int kind = t->block_kind;
		if (kind == BLOCK_NONE ||
				((kind == BLOCK_PRIM || kind == BLOCK_TIMEOUT) && mainReturned))
			return false;
		int checked;
		if (!region_reads_latest(t, seenLoc, seenW, &checked) || checked == 0)
			return false;
		if (kind == BLOCK_TIMEOUT)
			deadlock_by_timeouts = true;
		someBlocked = true;
	}
	return someBlocked;
}
