#include <stdio.h>
#include <string>

#include "model.h"
#include "execution.h"
#include "action.h"
#include "cmodelint.h"
#include "snapshot-interface.h"
#include "threads-model.h"
#include "datarace.h"
#include "trust.h"

memory_order orders[6] = {
	memory_order_relaxed, memory_order_consume, memory_order_acquire,
	memory_order_release, memory_order_acq_rel, memory_order_seq_cst,
};

/* ---  helper functions --- */
/* Touch the program's address before entering the model: a bad pointer
 * then faults in program context and is reported as a bug of this
 * execution, instead of faulting inside the model and aborting the run. */
#define PROBE(p) ((void)*(volatile char *)(p))

uint64_t model_rmwrcas_action_helper(void *obj, int atomic_index, uint64_t oldval, int size, const char *position) {
	createModelIfNotExist(); PROBE(obj);
	return model->switch_thread((new ModelAction(ATOMIC_RMWRCAS, position, orders[atomic_index], obj, oldval, size))->set_access_size(size));
}

/** The read of a CAS with distinct success and failure orders: the
 *  failure order governs the read if the CAS fails. */
static uint64_t model_rmwrcas2_action_helper(void *obj, int atomic_index, int atomic_index_fail,
																						 uint64_t oldval, int size, const char *position) {
	createModelIfNotExist(); PROBE(obj);
	ModelAction *act = new ModelAction(ATOMIC_RMWRCAS, position, orders[atomic_index], obj, oldval, size);
	act->set_cas_fail_mo(orders[atomic_index_fail]);
	act->set_access_size(size);
	return model->switch_thread(act);
}

uint64_t model_rmwr_action_helper(void *obj, int atomic_index, const char *position) {
	createModelIfNotExist(); PROBE(obj);
	return model->switch_thread(new ModelAction(ATOMIC_RMWR, position, orders[atomic_index], obj));
}

/* the read part of an RMW, with its width */
uint64_t model_rmwr_sized_action_helper(void *obj, int atomic_index, int bytes, const char *position) {
	createModelIfNotExist(); PROBE(obj);
	return model->switch_thread((new ModelAction(ATOMIC_RMWR, position, orders[atomic_index], obj))->set_access_size(bytes));
}

void model_rmw_action_helper(void *obj, uint64_t val, int atomic_index, const char * position) {
	createModelIfNotExist(); PROBE(obj);
	model->switch_thread(new ModelAction(ATOMIC_RMW, position, orders[atomic_index], obj, val));
}

void model_rmwc_action_helper(void *obj, int atomic_index, const char *position) {
	createModelIfNotExist(); PROBE(obj);
	model->switch_thread(new ModelAction(ATOMIC_RMWC, position, orders[atomic_index], obj));
}

// cds volatile loads
#define VOLATILELOAD(size) \
	uint ## size ## _t cds_volatile_load ## size(void * obj, const char * position) { \
		createModelIfNotExist(); PROBE(obj);                                                      \
		return (uint ## size ## _t)model->switch_thread((new ModelAction(ATOMIC_READ, position, memory_order_volatile_load, obj))->set_access_size(size / 8)); \
	}

VOLATILELOAD(8)
VOLATILELOAD(16)
VOLATILELOAD(32)
VOLATILELOAD(64)

// cds volatile stores
#define VOLATILESTORE(size) \
	void cds_volatile_store ## size (void * obj, uint ## size ## _t val, const char * position) { \
		createModelIfNotExist(); PROBE(obj);                                                      \
		model->switch_thread((new ModelAction(ATOMIC_WRITE, position, memory_order_volatile_store, obj, (uint64_t) val))->set_access_size(size / 8)); \
		*((volatile uint ## size ## _t *)obj) = val;            \
		thread_id_t tid = thread_current_id();           \
		for(int i=0;i < size / 8;i++) {                         \
			atomraceCheckWrite(tid, (void *)(((char *)obj)+i));          \
		}                                                       \
	}

VOLATILESTORE(8)
VOLATILESTORE(16)
VOLATILESTORE(32)
VOLATILESTORE(64)

// cds atomic inits
#define CDSATOMICINT(size)                                              \
	void cds_atomic_init ## size (void * obj, uint ## size ## _t val, const char * position) { \
		createModelIfNotExist(); PROBE(obj);                                                      \
		model->switch_thread((new ModelAction(ATOMIC_INIT, position, memory_order_relaxed, obj, (uint64_t) val))->set_access_size(size / 8)); \
		*((volatile uint ## size ## _t *)obj) = val;                                 \
		thread_id_t tid = thread_current_id();           \
		for(int i=0;i < size / 8;i++) {                       \
			atomraceCheckWrite(tid, (void *)(((char *)obj)+i));          \
		}                                                       \
	}

CDSATOMICINT(8)
CDSATOMICINT(16)
CDSATOMICINT(32)
CDSATOMICINT(64)

// cds atomic loads
#define CDSATOMICLOAD(size)                                             \
	uint ## size ## _t cds_atomic_load ## size(void * obj, int atomic_index, const char * position) { \
		createModelIfNotExist(); PROBE(obj);                                                      \
		uint ## size ## _t val = (uint ## size ## _t)model->switch_thread( \
			(new ModelAction(ATOMIC_READ, position, orders[atomic_index], obj))->set_access_size(size / 8)); \
		thread_id_t tid = thread_current_id();           \
		for(int i=0;i < size / 8;i++) {                         \
			atomraceCheckRead(tid, (void *)(((char *)obj)+i));    \
		}                                                       \
		return val; \
	}

CDSATOMICLOAD(8)
CDSATOMICLOAD(16)
CDSATOMICLOAD(32)
CDSATOMICLOAD(64)

// cds atomic stores
#define CDSATOMICSTORE(size)                                            \
	void cds_atomic_store ## size(void * obj, uint ## size ## _t val, int atomic_index, const char * position) { \
		createModelIfNotExist(); PROBE(obj);                                                        \
		model->switch_thread((new ModelAction(ATOMIC_WRITE, position, orders[atomic_index], obj, (uint64_t) val))->set_access_size(size / 8)); \
		*((volatile uint ## size ## _t *)obj) = val;                     \
		thread_id_t tid = thread_current_id();           \
		for(int i=0;i < size / 8;i++) {                       \
			atomraceCheckWrite(tid, (void *)(((char *)obj)+i));          \
		}                                                       \
	}

CDSATOMICSTORE(8)
CDSATOMICSTORE(16)
CDSATOMICSTORE(32)
CDSATOMICSTORE(64)


#define _ATOMIC_RMW_(__op__, size, addr, val, atomic_index, position)            \
	({                                                                      \
		uint ## size ## _t _old = model_rmwr_sized_action_helper(addr, atomic_index, size / 8, position);   \
		uint ## size ## _t _copy = _old;                                          \
		uint ## size ## _t _val = val;                                            \
		_copy __op__ _val;                                                    \
		model_rmw_action_helper(addr, (uint64_t) _copy, atomic_index, position);        \
		*((volatile uint ## size ## _t *)addr) = _copy;                  \
		thread_id_t tid = thread_current_id();           \
		for(int i=0;i < size / 8;i++) {                       \
			atomraceCheckRead(tid,  (void *)(((char *)addr)+i));  \
			recordWrite(tid, (void *)(((char *)addr)+i));         \
		}                                                       \
		return _old;                                            \
	})

// cds atomic exchange
#define CDSATOMICEXCHANGE(size)                                         \
	uint ## size ## _t cds_atomic_exchange ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( =, size, addr, val, atomic_index, position);          \
	}

CDSATOMICEXCHANGE(8)
CDSATOMICEXCHANGE(16)
CDSATOMICEXCHANGE(32)
CDSATOMICEXCHANGE(64)

// cds atomic fetch add
#define CDSATOMICADD(size)                                              \
	uint ## size ## _t cds_atomic_fetch_add ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( +=, size, addr, val, atomic_index, position);         \
	}

CDSATOMICADD(8)
CDSATOMICADD(16)
CDSATOMICADD(32)
CDSATOMICADD(64)

// cds atomic fetch sub
#define CDSATOMICSUB(size)                                              \
	uint ## size ## _t cds_atomic_fetch_sub ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( -=, size, addr, val, atomic_index, position);         \
	}

CDSATOMICSUB(8)
CDSATOMICSUB(16)
CDSATOMICSUB(32)
CDSATOMICSUB(64)

// cds atomic fetch and
#define CDSATOMICAND(size)                                              \
	uint ## size ## _t cds_atomic_fetch_and ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( &=, size, addr, val, atomic_index, position);         \
	}

CDSATOMICAND(8)
CDSATOMICAND(16)
CDSATOMICAND(32)
CDSATOMICAND(64)

// cds atomic fetch or
#define CDSATOMICOR(size)                                               \
	uint ## size ## _t cds_atomic_fetch_or ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( |=, size, addr, val, atomic_index, position);         \
	}

CDSATOMICOR(8)
CDSATOMICOR(16)
CDSATOMICOR(32)
CDSATOMICOR(64)

// cds atomic fetch xor
#define CDSATOMICXOR(size)                                              \
	uint ## size ## _t cds_atomic_fetch_xor ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( ^=, size, addr, val, atomic_index, position);         \
	}

CDSATOMICXOR(8)
CDSATOMICXOR(16)
CDSATOMICXOR(32)
CDSATOMICXOR(64)

// cds atomic fetch max/min (signed and unsigned) and nand: _copy is the
// old value, _val the operand
#define CDSATOMICFN(name, size, expr)                                    \
	uint ## size ## _t cds_atomic_fetch_ ## name ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( = (expr) ? _copy : _val; (void), size, addr, val, atomic_index, position); \
	}
#define CDSATOMICMINMAX(size)                                                         \
	CDSATOMICFN(max, size, (int ## size ## _t)_copy > (int ## size ## _t)_val)       \
	CDSATOMICFN(min, size, (int ## size ## _t)_copy < (int ## size ## _t)_val)       \
	CDSATOMICFN(umax, size, _copy > _val)                                            \
	CDSATOMICFN(umin, size, _copy < _val)                                            \
	uint ## size ## _t cds_atomic_fetch_nand ## size(void* addr, uint ## size ## _t val, int atomic_index, const char * position) { \
		_ATOMIC_RMW_( = ~(_copy & _val); (void), size, addr, val, atomic_index, position); \
	}

CDSATOMICMINMAX(8)
CDSATOMICMINMAX(16)
CDSATOMICMINMAX(32)
CDSATOMICMINMAX(64)

// cds atomic compare and exchange
// In order to accomodate the LLVM PASS, the return values are not true or false.

#define _ATOMIC_CMPSWP_WEAK_ _ATOMIC_CMPSWP_
#define _ATOMIC_CMPSWP_(size, addr, expected, desired, atomic_index, atomic_index_fail, position)          \
	({                                                                                              \
		uint ## size ## _t _desired = desired;                                                            \
		uint ## size ## _t _expected = expected;                                                          \
		uint ## size ## _t _old = model_rmwrcas2_action_helper(addr, atomic_index, atomic_index_fail, _expected, sizeof(_expected), position); \
		if (_old == _expected) {                                                                    \
			model_rmw_action_helper(addr, (uint64_t) _desired, atomic_index, position); \
			*((volatile uint ## size ## _t *)addr) = desired;                        \
			thread_id_t tid = thread_current_id();           \
			for(int i=0;i < size / 8;i++) {                       \
				recordWrite(tid, (void *)(((char *)addr)+i));         \
			}                                                       \
			return _expected; }                                     \
		else {                                                                                        \
			model_rmwc_action_helper(addr, atomic_index_fail, position); _expected = _old; return _old; }         \
	})

// atomic_compare_exchange version 1: the CmpOperand (corresponds to expected)
// extracted from LLVM IR is an integer type.
#define CDSATOMICCASV1(size)                                            \
	uint ## size ## _t cds_atomic_compare_exchange ## size ## _v1(void* addr, uint ## size ## _t expected, uint ## size ## _t desired, int atomic_index_succ, int atomic_index_fail, const char *position) { \
		_ATOMIC_CMPSWP_(size, addr, expected, desired, atomic_index_succ, atomic_index_fail, position); \
	}

CDSATOMICCASV1(8)
CDSATOMICCASV1(16)
CDSATOMICCASV1(32)
CDSATOMICCASV1(64)

// atomic_compare_exchange version 2
#define CDSATOMICCASV2(size)                                            \
	bool cds_atomic_compare_exchange ## size ## _v2(void* addr, uint ## size ## _t* expected, uint ## size ## _t desired, int atomic_index_succ, int atomic_index_fail, const char *position) { \
		uint ## size ## _t ret = cds_atomic_compare_exchange ## size ## _v1(addr, *expected, desired, atomic_index_succ, atomic_index_fail, position); \
		if (ret == *expected) {return true;} else {return false;}               \
	}

CDSATOMICCASV2(8)
CDSATOMICCASV2(16)
CDSATOMICCASV2(32)
CDSATOMICCASV2(64)

// cds atomic thread fence

void cds_atomic_thread_fence(int atomic_index, const char * position) {
	createModelIfNotExist();
	model->switch_thread(
		new ModelAction(ATOMIC_FENCE, position, orders[atomic_index], FENCE_LOCATION)
		);
}

/*
 #define _ATOMIC_CMPSWP_( __a__, __e__, __m__, __x__ )                         \
        ({ volatile __typeof__((__a__)->__f__)* __p__ = & ((__a__)->__f__);   \
                __typeof__(__e__) __q__ = (__e__);                            \
                __typeof__(__m__) __v__ = (__m__);                            \
                bool __r__;                                                   \
                __typeof__((__a__)->__f__) __t__=(__typeof__((__a__)->__f__)) model_rmwr_action((void *)__p__, __x__); \
                if (__t__ == * __q__ ) {                                      \
                        model_rmw_action((void *)__p__, __x__, (uint64_t) __v__); __r__ = true; } \
                else {  model_rmwc_action((void *)__p__, __x__); *__q__ = __t__;  __r__ = false;} \
                __r__; })

 #define _ATOMIC_FENCE_( __x__ ) \
        ({ model_fence_action(__x__);})
 */

/*

 #define _ATOMIC_MODIFY_( __a__, __o__, __m__, __x__ )                         \
        ({ volatile __typeof__((__a__)->__f__)* __p__ = & ((__a__)->__f__);   \
        __typeof__((__a__)->__f__) __old__=(__typeof__((__a__)->__f__)) model_rmwr_action((void *)__p__, __x__); \
        __typeof__(__m__) __v__ = (__m__);                                    \
        __typeof__((__a__)->__f__) __copy__= __old__;                         \
        __copy__ __o__ __v__;                                                 \
        model_rmw_action((void *)__p__, __x__, (uint64_t) __copy__);          \
        __old__ = __old__;  Silence clang (-Wunused-value)                    \
         })
 */

/** assume(cond): executions where cond is false are discarded.  In TruSt
 *  mode the thread blocks forever (GenMC's semantics: the execution is
 *  counted as blocked); when fuzzing, the execution is abandoned. */
void cds_assume(int cond, const char * position) {
	if (cond)
		return;
	createModelIfNotExist();
	if (trust) {
		model->switch_thread(new ModelAction(ASSUME_FAIL, position, memory_order_seq_cst, FENCE_LOCATION));
		ASSERT(0);	/* never resumed */
	} else {
		model->get_execution()->set_assert();
		model->switch_thread(NULL);
	}
}

void model_assume(bool cond) {
	cds_assume(cond, "assume");
}

/** Called by CDSPass on the backedge of a side-effect-free loop: taking
 *  the backedge would only repeat the iteration with fresh loads, so in
 *  exhaustive mode the thread blocks (GenMC's spin-assume). */
void cds_spin_annot(int pred, int64_t c, int bits) {
	if (trust)
		trust->setSpinAnnot(thread_current_id(), pred, c, bits);
}

void cds_block_region(int kind) {
	if (trust)
		model->get_execution()->mark_block_region(kind);
}

void cds_spin_start() {
	cds_block_region(BLOCK_SPIN);
	if (trust)
		trust->spinIterationWrote(thread_current_id());
}

void cds_spin_block(const char * position) {
	if (trust && (!trust->spinIterationWrote(thread_current_id()) ||
								trust->spinOverBound(thread_current_id())))
		cds_assume(0, position);
}

/* Spin loops with their own write counter (nested loops each keep one):
 * the pass calls cds_spin_begin at the loop header and hands its result to
 * cds_spin_end on the backedge, or to cds_zne_fai_since in a FAI ZNE loop.
 * report = 0 marks a loop whose block must never be reported as a
 * deadlock (a CAS retry loop that reuses the failed CAS's value: GenMC's
 * spin-assume reduces it, but the value read is not what decides it). */
uint64_t cds_spin_begin(int report) {
	cds_block_region(report ? BLOCK_SPIN : BLOCK_NONE);
	if (!trust)
		return 0;
	thread_id_t tid = thread_current_id();
	return ((uint64_t)(uint32_t)trust->effWriteCount(tid, true) << 32) |
				 (uint32_t)trust->effWriteCount(tid, false);
}

void cds_spin_end(const char * position, uint64_t start) {
	if (!trust)
		return;
	thread_id_t tid = thread_current_id();
	if ((uint32_t)trust->effWriteCount(tid, false) == (uint32_t)start ||
			trust->spinOverBound(tid))
		cds_assume(0, position);
}

/* The same with a per-loop record (two words the pass allocates per
 * loop): cds_spin_enter fills it at the header, and cds_spin_exit and
 * cds_zne_fai_rec first restore the loop's own block region from it, so
 * a nested loop's header does not replace the outer loop's region and
 * report kind. */
void cds_spin_enter(int report, uint64_t * rec) {
	uint64_t c = cds_spin_begin(report);
	if (!trust) {
		/* fuzzing: the thread's writes, for the lone-spinner check
		 * (none before the model exists) */
		bool on = model && !GET_MODEL_FLAG && thread_current() != NULL;
		rec[0] = on ? model->get_execution()->thread_writes(thread_current_id()) : 0;
		rec[1] = on && report;
		return;
	}
	rec[0] = c;
	rec[1] = model->get_execution()->get_block_region();
}

void cds_spin_exit(const char * position, const uint64_t * rec) {
	if (!trust) {
		if (rec[1])
			model->get_execution()->check_lone_spin((unsigned int)rec[0], position);
		return;
	}
	model->get_execution()->set_block_region(rec[1]);
	cds_spin_end(position, rec[0]);
}

void cds_zne_fai_rec(void * obj, const char * position, const uint64_t * rec) {
	if (!trust)
		return;
	model->get_execution()->set_block_region(rec[1]);
	cds_zne_fai_since(obj, position, rec[0]);
}

void cds_zne_fai_since(void * obj, const char * position, uint64_t start) {
	if (trust) {
		trust->setZneStart(thread_current_id(), (int)(start >> 32));
		model->switch_thread(new ModelAction(ZNE_WAIT, position, memory_order_seq_cst,
																				 thread_current(), (uint64_t)(uintptr_t)obj, 0));
	}
}

/** Called by CDSPass before the fetch-and-op that undoes the loop's first
 *  one (GenMC's FAI zero-net-effect loops): in exhaustive mode the thread
 *  waits while the iteration had no visible effect. */
void cds_zne_fai(void * obj, const char * position) {
	if (trust)
		trust->setZneStart(thread_current_id(), -1);
	if (trust)
		model->switch_thread(new ModelAction(ZNE_WAIT, position, memory_order_seq_cst,
																				 thread_current(), (uint64_t)(uintptr_t)obj, 0));
}

/** Called by CDSPass before the unlock of a loop iteration that only locks,
 *  reads and unlocks (GenMC's lock zero-net-effect loops): the iteration
 *  failed, so in exhaustive mode the thread blocks. */
void cds_zne_lock(const char * position) {
	if (trust) {
		/* the loop's reads were plain loads under the lock: not checkable */
		cds_block_region(BLOCK_NONE);
		cds_assume(0, position);
	}
}

TrustSite::TrustSite(uintptr_t site) : set(false) {
	Thread *t = model && !GET_MODEL_FLAG ? thread_current() : NULL;
	if (t != NULL && t->trust_site == 0) {
		t->trust_site = site;
		set = true;
	}
}

TrustSite::~TrustSite() {
	if (set)
		thread_current()->trust_site = 0;
}

TrustMark trust_timeout_mark() {
	/* the timed call's reads decide its block (blocked_is_deadlock) */
	cds_block_region(BLOCK_PRIM);
	thread_id_t tid = thread_current_id();
	TrustMark m;
	m.eff = trust->iterationEffective(tid);
	m.reads = trust->readCount(tid);
	m.repeats = 0;
	m.start = (modelclock_t)(model->get_execution()->get_block_region() >> 2);
	m.site = thread_current()->trust_site;
	return m;
}

bool trust_timeout_blocks(const void *loc, const TrustMark &mark) {
	return trust->timeoutCheck(thread_current_id(), loc, mark) != 0;
}

void trust_timeout_block(const void *loc, const TrustMark &mark, const char *pos) {
	thread_id_t tid = thread_current_id();
	if (trust->timeoutCheck(tid, loc, mark) == 2) {
		cds_block_region(BLOCK_NONE);	/* cut off by the event bound */
		cds_assume(0, pos);
	}
	/* the deadlock check covers the whole retry loop: a stale read of its
	 * stop flag, or of the mutex it relocks, means it is not stuck
	 * (review round 2, finding 1) */
	model->get_execution()->set_block_region(
		((uint64_t)trust->timeoutRegionStart(tid) << 2) | BLOCK_TIMEOUT);
	/* blocks; resumed if nothing else can change what the loop sees */
	model->switch_thread(new ModelAction(TIMEOUT_WAIT, pos, memory_order_seq_cst, FENCE_LOCATION));
	trust->timeoutResumed(tid);
}

void trust_timeout(const void *loc, const TrustMark &mark, const char *pos) {
	if (trust->timeoutCheck(thread_current_id(), loc, mark))
		trust_timeout_block(loc, mark, pos);
	trust->noteTimeout(thread_current_id(), loc, mark);
}

void trust_sleep_point(const char *pos, int repeats) {
	if (!trust || !model || GET_MODEL_FLAG || thread_current() == NULL)
		return;
	TrustMark m = trust_timeout_mark();
	m.repeats = repeats;
	trust_timeout(NULL, m, pos);
}

/* GenMC compatibility (subset of genmc.h) */
void __VERIFIER_assume(int cond) {
	cds_assume(cond, "__VERIFIER_assume");
}

void __VERIFIER_assert(int cond) {
	if (!cond) {
		createModelIfNotExist();	/* may be the program's first model call */
		model->assert_user_bug("__VERIFIER_assert failed");
	}
}

void __VERIFIER_error(void) {
	createModelIfNotExist();
	model->assert_user_bug("__VERIFIER_error called");
}

void cds_func_entry(const char * funcName) {
}

void cds_func_exit(const char * funcName) {
}
