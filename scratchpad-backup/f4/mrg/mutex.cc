#include "mutex.h"

#include "model.h"
#include "execution.h"
#include "threads-model.h"
#include "clockvector.h"
#include "action.h"
#include "trust.h"
#include "datarace.h"
#include "cmodelint.h"

/* TruSt mode encodes a mutex as an atomic word, as GenMC does: lock is an
 * acquire CAS 0 -> 1 that blocks the thread (assume) when it reads 1, so a
 * later unlock (a release store of 0) can revisit it; trylock is a CAS;
 * unlock is a release store.  Memory order indices: 2 acquire, 3 release. */
#define TRUST_ACQ 2
#define TRUST_REL 3
uint64_t model_rmwrcas_action_helper(void *obj, int atomic_index, uint64_t oldval, int size, const char *position);
void model_rmw_action_helper(void *obj, uint64_t val, int atomic_index, const char * position);
void model_rmwc_action_helper(void *obj, int atomic_index, const char *position);

namespace cdsc {

mutex::mutex(int type)
{
	state.locked = NULL;
	thread_id_t tid = thread_current_id();
	state.alloc_tid = tid;
	ClockVector *cv = model->get_execution()->get_cv(tid);
	state.alloc_clock = cv  == NULL ? 0 : cv->getClock(tid);

	// For recursive mutex
	state.type = type;
	state.lock_count = 0;
	state.word = 0;
	state.wordp = &state.word;
	if (trust)
		resetShadow(&state.word, sizeof(state.word));
}

void mutex::set_word_location(void *p, bool init)
{
	state.wordp = (uint64_t *) p;
	if (!init)
		return;		/* as for condition variables */
	*state.wordp = 0;
	if (trust) {
		/* a modelled store, as for condition variables */
		resetShadow(state.wordp, sizeof(uint64_t));
		cds_atomic_store64(state.wordp, 0, 0, "mutex init");
	}
}

/** TruSt mode: try to take the lock word.  Returns true on success. */
static bool trust_cas_lock(struct mutex_state *state, const char *pos)
{
	uint64_t old = model_rmwrcas_action_helper(state->wordp, TRUST_ACQ, 0, sizeof(uint64_t), pos);
	if (old == 0) {
		model_rmw_action_helper(state->wordp, 1, TRUST_ACQ, pos);	/* the model stores 1 */
		return true;
	}
	model_rmwc_action_helper(state->wordp, TRUST_ACQ, pos);
	return false;
}

void mutex::lock()
{
	if (trust) {
		Thread *me = thread_current();
		if (state.type == PTHREAD_MUTEX_RECURSIVE && state.locked == me) {
			state.lock_count++;
			return;
		}
		cds_block_region(BLOCK_PRIM);
		if (!trust_cas_lock(&state, "mutex lock"))
			cds_assume(0, "mutex lock (blocked)");
		state.locked = me;
		state.lock_count = 1;
		return;
	}
	model->switch_thread(new ModelAction(ATOMIC_LOCK, std::memory_order_seq_cst, this));
}

bool mutex::try_lock()
{
	if (trust) {
		Thread *me = thread_current();
		if (state.type == PTHREAD_MUTEX_RECURSIVE && state.locked == me) {
			state.lock_count++;
			return true;
		}
		if (!trust_cas_lock(&state, "mutex trylock"))
			return false;
		state.locked = me;
		state.lock_count = 1;
		return true;
	}
	return model->switch_thread(new ModelAction(ATOMIC_TRYLOCK, std::memory_order_seq_cst, this));
}

void mutex::unlock()
{
	if (trust) {
		if (state.type == PTHREAD_MUTEX_RECURSIVE && state.lock_count > 1) {
			state.lock_count--;
			return;
		}
		state.locked = NULL;
		state.lock_count = 0;
		cds_atomic_store64(state.wordp, 0, TRUST_REL, "mutex unlock");
		return;
	}
	model->switch_thread(new ModelAction(ATOMIC_UNLOCK, std::memory_order_seq_cst, this));
}

}
