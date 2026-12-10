#include "mutex.h"
#include "model.h"
#include <condition_variable>
#include "action.h"
#include "trust.h"
#include "threads-model.h"
#include "datarace.h"
#include "cmodelint.h"

/* TruSt mode (-g) encodes a condition variable as one 64-bit atomic word,
 * in the style of the mutex encoding (mutex.cc), so that every value a
 * thread sees is an event of the execution graph and replays agree.
 *
 * A signal must wake at most one waiter, and only a thread that was
 * waiting when it was sent: a waiter that comes later must not take it,
 * or a lost wakeup (and the deadlock that follows) would be hidden.  As in
 * glibc, waiters form two groups.  G2 holds the waiters that no signal can
 * wake yet; G1, the older ones, which the signals sent so far are for.
 * The word holds four 16-bit fields:
 *   gen  the number of the current G1;
 *   g2   the number of waiters in G2;
 *   g1w  the number of waiters in G1 that no signal has picked yet;
 *   g1t  the number of signals sent to G1 that no waiter has taken yet.
 *  - wait, still holding the mutex, joins G2 (g2 + 1) and notes the number
 *    G2 will have when it becomes G1, mygen = gen + 1.  It then unlocks
 *    the mutex and reads the word.  Once gen >= mygen it is in G1, and it
 *    takes a signal with a CAS (g1t - 1); otherwise it blocks (assume),
 *    and the write of a later signal revisits the read.
 *  - signal: if some waiter of G1 is not picked yet, it picks one
 *    (g1w - 1, g1t + 1).  Otherwise, if G2 is not empty, G2 becomes G1
 *    (gen + 1, g1w = g2 - 1, g2 = 0, g1t = 1).  That needs every signal
 *    of the old G1 taken, or a waiter of the new G1 could take one of
 *    them: until then the signaller waits (assume; the CAS of the waiter
 *    that takes the last one revisits it).  Those waiters can all run,
 *    so this only delays the signal.  With no waiter, the signal is lost.
 *  - broadcast picks every waiter: G1 and G2 merge into one G1 with a
 *    signal for each (gen + 1 if G2 is not empty).  Older waiters still in
 *    G1 then take any of them, which is fine since every waiter gets one.
 *  - a timed wait reads the word once: in G1 with a signal there, it takes
 *    it; otherwise it times out and leaves its group (g2 - 1, or g1w - 1:
 *    in G1 with no signal left, no signal picked it).  The read's
 *    reads-from choice explores both outcomes.
 * Signals and waits are CAS loops on the word (acquire load, acq_rel
 * CAS), so a waiter that was signalled synchronizes with the signaller.
 * Nothing here wakes a waiter spuriously, and nothing depends on thread
 * ids.  Unlike fuzzing mode, -g does not explore spurious wakeups. */
#define TRUST_ACQ 2
#define TRUST_ACQREL 4

#define CV_G1T(v) ((uint16_t)(v))
#define CV_G1W(v) ((uint16_t)((v) >> 16))
#define CV_G2(v) ((uint16_t)((v) >> 32))
#define CV_GEN(v) ((uint16_t)((v) >> 48))
static uint64_t cv_pack(uint16_t gen, uint16_t g2, uint16_t g1w, uint16_t g1t)
{
	return ((uint64_t)gen << 48) | ((uint64_t)g2 << 32) | ((uint64_t)g1w << 16) | g1t;
}

/** Is a waiter that joined for group mygen in G1 now? */
static bool cv_in_g1(uint64_t v, uint16_t mygen)
{
	return (int16_t)(uint16_t)(CV_GEN(v) - mygen) >= 0;
}

static uint64_t cv_load(uint64_t *p, const char *pos)
{
	return cds_atomic_load64(p, TRUST_ACQ, pos);
}

static bool cv_cas(uint64_t *p, uint64_t v, uint64_t nv, const char *pos)
{
	return cds_atomic_compare_exchange64_v1(p, v, nv, TRUST_ACQREL, TRUST_ACQ, pos) == v;
}

namespace cdsc {

condition_variable::condition_variable() {
	state.seq = 0;
	state.seqp = &state.seq;
	if (trust)
		resetShadow(&state.seq, sizeof(state.seq));

}

condition_variable::~condition_variable() {

}

void condition_variable::notify_one() {
	if (trust) {
		const char *pos = "cond notify";
		while (true) {
			cds_block_region(BLOCK_PRIM);
			uint64_t v = cv_load(state.seqp, pos), nv;
			if (CV_G1W(v) > 0)
				nv = cv_pack(CV_GEN(v), CV_G2(v), CV_G1W(v) - 1, CV_G1T(v) + 1);
			else if (CV_G2(v) > 0) {
				if (CV_G1T(v) > 0)
					cds_assume(0, "cond notify (waits for G1 to take its signals)");
				nv = cv_pack(CV_GEN(v) + 1, 0, CV_G2(v) - 1, 1);
			} else
				return;	/* no waiter: the signal is lost */
			if (cv_cas(state.seqp, v, nv, pos))
				return;
		}
	}
	model->switch_thread(new ModelAction(ATOMIC_NOTIFY_ONE, std::memory_order_seq_cst, this));
}

void condition_variable::notify_all() {
	if (trust) {
		const char *pos = "cond notify_all";
		while (true) {
			uint64_t v = cv_load(state.seqp, pos);
			if (CV_G1W(v) == 0 && CV_G2(v) == 0)
				return;
			uint64_t nv = cv_pack(CV_GEN(v) + (CV_G2(v) > 0), 0, 0,
														CV_G1T(v) + CV_G1W(v) + CV_G2(v));
			if (cv_cas(state.seqp, v, nv, pos))
				return;
		}
	}
	model->switch_thread(new ModelAction(ATOMIC_NOTIFY_ALL, std::memory_order_seq_cst, this));
}

/** TruSt mode: join G2; returns the waiter's group number. */
unsigned short condition_variable::trust_join(const char *pos) {
	while (true) {
		uint64_t v = cv_load(state.seqp, pos);
		if (cv_cas(state.seqp, v, cv_pack(CV_GEN(v), CV_G2(v) + 1, CV_G1W(v), CV_G1T(v)), pos))
			return CV_GEN(v) + 1;
	}
}

void condition_variable::wait(mutex& lock) {
	if (trust) {
		const char *pos = "cond wait";
		uint16_t mygen = trust_join(pos);
		lock.unlock();
		while (true) {
			cds_block_region(BLOCK_PRIM);
			uint64_t v = cv_load(state.seqp, pos);
			if (!cv_in_g1(v, mygen) || CV_G1T(v) == 0)
				cds_assume(0, "cond wait (blocked)");
			if (cv_cas(state.seqp, v, cv_pack(CV_GEN(v), CV_G2(v), CV_G1W(v), CV_G1T(v) - 1), pos))
				break;
		}
		lock.lock();
		return;
	}
	model->switch_thread(new ModelAction(ATOMIC_WAIT, std::memory_order_seq_cst, this, (uint64_t) &lock));
	//relock as a second action
	lock.lock();
}

void condition_variable::set_word_location(void *p, bool init) {
	state.seqp = (uint64_t *)p;
	/* First used without pthread_cond_init (a static initializer, or
	 * std::condition_variable): the program's own initializing stores
	 * are the word's first writes, or the word goes on from its previous
	 * life at this address, where every waiter has left (a valid state).
	 * A store here, by whichever thread uses it first, would not happen
	 * before the other threads' first accesses. */
	if (!init)
		return;
	*state.seqp = 0;
	if (trust) {
		/* a modelled store: the word may have had a previous life at
		 * this address (a re-init), whose writes the next waiter must
		 * not read (they were lost before: the executions blocked) */
		resetShadow(state.seqp, sizeof(uint64_t));
		cds_atomic_store64(state.seqp, 0, 0, "cond init");
	}
}

/* TruSt mode: as wait, but where wait would block, time out instead. */
bool condition_variable::trust_timed_wait(mutex& lock) {
	const char *pos = "cond timedwait";
	TrustMark mark = trust_timeout_mark();
	uint16_t mygen = trust_join(pos);
	lock.unlock();
	bool timedout;
	while (true) {
		cds_block_region(BLOCK_PRIM);
		uint64_t v = cv_load(state.seqp, pos), nv;
		if (cv_in_g1(v, mygen)) {
			/* a signal is there: take it; otherwise no signal picked
			 * this waiter (g1w > 0), which times out */
			timedout = CV_G1T(v) == 0;
			if (!timedout)
				nv = cv_pack(CV_GEN(v), CV_G2(v), CV_G1W(v), CV_G1T(v) - 1);
			else
				nv = cv_pack(CV_GEN(v), CV_G2(v), CV_G1W(v) - 1, CV_G1T(v));
		} else {
			timedout = true;
			nv = cv_pack(CV_GEN(v), CV_G2(v) - 1, CV_G1W(v), CV_G1T(v));
		}
		/* A timeout that repeats the previous one with no write in
		 * between (a retry loop that observed nothing new) blocks
		 * instead, still a waiter, as GenMC does for spin loops: else
		 * the loop runs to the event bound.  The read is revisited by a
		 * signal, or the loop's other reads by their writes. */
		if (timedout && trust_timeout_blocks(state.seqp, mark))
			trust_timeout_block(state.seqp, mark, "cond timedwait (repeated timeout)");
		if (cv_cas(state.seqp, v, nv, pos))
			break;
	}
	lock.lock();
	if (timedout)
		trust->noteTimeout(thread_current_id(), state.seqp, mark);
	return timedout;
}
}
