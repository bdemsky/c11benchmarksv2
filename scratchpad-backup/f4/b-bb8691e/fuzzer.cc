#include "fuzzer.h"
#include <stdlib.h>
#include "threads-model.h"
#include "model.h"
#include "execution.h"
#include "action.h"

int Fuzzer::selectWrite(ModelAction *read, SnapVector<ModelAction *> * rf_set) {
	int random_index = random() % rf_set->size();
	return random_index;
}

Thread * Fuzzer::selectThread(int * threadlist, int numthreads) {
	int random_index = random() % numthreads;
	int thread = threadlist[random_index];
	thread_id_t curr_tid = int_to_id(thread);
	return model->get_thread(curr_tid);
}

Thread * Fuzzer::selectNotify(simple_action_list_t * waiters) {
	int numwaiters = waiters->size();
	int random_index = random() % numwaiters;
	sllnode<ModelAction*> * it = waiters->begin();
	while(random_index--)
		it=it->getNext();
	Thread *thread = model->get_thread(it->getVal());
	waiters->erase(it);
	return thread;
}

bool Fuzzer::shouldSleep(const ModelAction *sleep) {
	return true;
}

bool Fuzzer::shouldWake(const ModelAction *sleep) {
	return model->get_execution()->wake_time(sleep) <= model_now_ns(CLOCK_MONOTONIC);
}

/* Decide whether wait should spuriously fail or not */
bool Fuzzer::waitShouldFail(ModelAction * wait)
{
	if ((random() & 1) == 0) {
		// The time after which wait fail spuriously, in nanoseconds
		uint64_t time = random() % 1000000;
		wait->set_time(time + model_now_ns(CLOCK_MONOTONIC));
		return true;
	}

	return false;
}

bool Fuzzer::waitShouldWakeUp(const ModelAction * wait)
{
	return wait->get_time() <= model_now_ns(CLOCK_MONOTONIC);
}

/** A timed wait whose deadline (virtual monotonic time) has not passed
 *  waits; it times out only once the deadline is reached (it used to
 *  shorten the deadline at random, so waits timed out early). */
bool Fuzzer::randomizeWaitTime(ModelAction * timed_wait)
{
	return timed_wait->get_time() > model_now_ns(CLOCK_MONOTONIC);
}
