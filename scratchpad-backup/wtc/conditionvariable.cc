#include "mutex.h"
#include "model.h"
#include <condition_variable>
#include "action.h"
#include "trust.h"
#include "datarace.h"
#include "cmodelint.h"

/* TruSt mode encodes a condition variable with an atomic counter, in the
 * style of the mutex encoding (mutex.cc): notify is a release increment;
 * wait reads the counter, unlocks the mutex (a release store of its lock
 * word), and then blocks (assume) unless a second acquire read sees a
 * different value, so a notify between the unlock and the block is never
 * lost, and TruSt revisits a blocked wait when a notify writes.  Reading an
 * older counter value is a spurious wakeup, which POSIX allows; notify_one
 * may wake several waiters for the same reason.  Memory order indices:
 * 2 acquire, 3 release. */
#define TRUST_ACQ 2
#define TRUST_REL 3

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
		cds_atomic_fetch_add64(state.seqp, 1, TRUST_REL, "cond notify");
		return;
	}
	model->switch_thread(new ModelAction(ATOMIC_NOTIFY_ONE, std::memory_order_seq_cst, this));
}

void condition_variable::notify_all() {
	if (trust) {
		cds_atomic_fetch_add64(state.seqp, 1, TRUST_REL, "cond notify_all");
		return;
	}
	model->switch_thread(new ModelAction(ATOMIC_NOTIFY_ALL, std::memory_order_seq_cst, this));
}

void condition_variable::wait(mutex& lock) {
	if (trust) {
		cds_block_region(BLOCK_PRIM);
		uint64_t s = cds_atomic_load64(state.seqp, TRUST_ACQ, "cond wait");
		lock.unlock();
		if (cds_atomic_load64(state.seqp, TRUST_ACQ, "cond wait") == s)
			cds_assume(0, "cond wait (blocked)");
		lock.lock();
		return;
	}
	model->switch_thread(new ModelAction(ATOMIC_WAIT, std::memory_order_seq_cst, this, (uint64_t) &lock));
	//relock as a second action
	lock.lock();
}

void condition_variable::set_word_location(void *p) {
	state.seqp = (uint64_t *)p;
	*state.seqp = 0;
	if (trust)
		resetShadow(state.seqp, sizeof(uint64_t));
}

/* TruSt mode: as wait, but where wait would block, time out instead.  The
 * second read's reads-from choice explores both outcomes. */
bool condition_variable::trust_timed_wait(mutex& lock) {
	uint64_t s = cds_atomic_load64(state.seqp, TRUST_ACQ, "cond timedwait");
	lock.unlock();
	bool timedout = cds_atomic_load64(state.seqp, TRUST_ACQ, "cond timedwait") == s;
	lock.lock();
	return timedout;
}
}
