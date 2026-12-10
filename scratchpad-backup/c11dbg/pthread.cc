#include "common.h"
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
	model->switch_thread(new ModelAction(THREAD_YIELD, std::memory_order_seq_cst, thread_current(), VALUE_NONE));
	return 0;
}

void pthread_exit(void *value_ptr) {
	Thread * th = thread_current();
	th->set_pthread_return(value_ptr);
#ifdef TLS
	/* Exit the real thread: its TLS destructor finishes the model thread
	 * exactly as a normal return from the start routine does. */
	real_pthread_exit(NULL);
#else
	model->switch_thread(new ModelAction(THREADONLY_FINISH, std::memory_order_seq_cst, th));
	//Need to exit so we don't return to the program
	real_pthread_exit(NULL);
#endif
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
		m->lock();
	} else {
		return 1;
	}

	return 0;
}

int pthread_mutex_trylock(pthread_mutex_t *p_mutex) {
	createModelIfNotExist();
	ModelExecution *execution = model->get_execution();
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);
	return m->try_lock() ? 0 : EBUSY;
}
int pthread_mutex_unlock(pthread_mutex_t *p_mutex) {
	ModelExecution *execution = model->get_execution();
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	if (m != NULL) {
		m->unlock();
	} else {
		printf("try to unlock an untracked pthread_mutex\n");
		return 1;
	}

	return 0;
}

int pthread_mutex_timedlock (pthread_mutex_t *__restrict p_mutex,
														 const struct timespec *__restrict abstime) {
// timedlock just gives the option of giving up the lock, so return and let the scheduler decide which thread goes next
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
		m->lock();
		return 0;
	}

	return 1;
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

/* Read-write locks, as GenMC models them: one lock word per thread slot
 * (8 slots of 4 bytes inside the pthread_rwlock_t).  A reader takes its
 * own slot, a writer takes every slot in order.  A word holds 1 when taken
 * by a reader and 2 when taken by a writer, so unlock knows which it is.
 * Taking a word is an acquire CAS 0 -> v that, in -g mode, blocks the
 * thread when it fails (a later unlock revisits it); in fuzzing mode the
 * thread yields and retries.  Unlock is a release store of 0. */
#define CDS_RWLOCK_SLOTS 8
static uint32_t *rwlock_word(pthread_rwlock_t *rw, int i)
{
	static_assert(sizeof(pthread_rwlock_t) >= CDS_RWLOCK_SLOTS * sizeof(uint32_t),
								"pthread_rwlock_t too small");
	return (uint32_t *)rw + i;
}

static int rwlock_self()
{
	return id_to_int(thread_current_id()) % CDS_RWLOCK_SLOTS;
}

static bool rwlock_cas(uint32_t *w, uint32_t v, const char *pos)
{
	uint64_t old = model_rmwrcas_action_helper(w, 2, 0, sizeof(uint32_t), pos);
	if (old == 0) {
		model_rmw_action_helper(w, v, 2, pos);
		*w = v;
		return true;
	}
	model_rmwc_action_helper(w, 2, pos);
	return false;
}

static void rwlock_take(uint32_t *w, uint32_t v, const char *pos)
{
	while (!rwlock_cas(w, v, pos)) {
		if (trust)
			cds_assume(0, pos);
		sched_yield();
	}
}

int pthread_rwlock_init(pthread_rwlock_t *rw, const pthread_rwlockattr_t *attr) {
	createModelIfNotExist();
	for (int i = 0;i < CDS_RWLOCK_SLOTS;i++)
		*rwlock_word(rw, i) = 0;
	resetShadow(rw, CDS_RWLOCK_SLOTS * sizeof(uint32_t));
	return 0;
}

int pthread_rwlock_destroy(pthread_rwlock_t *rw) {
	return 0;
}

int pthread_rwlock_rdlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	rwlock_take(rwlock_word(rw, rwlock_self()), 1, "pthread_rwlock_rdlock");
	return 0;
}

int pthread_rwlock_tryrdlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	return rwlock_cas(rwlock_word(rw, rwlock_self()), 1, "pthread_rwlock_tryrdlock") ? 0 : EBUSY;
}

int pthread_rwlock_wrlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	for (int i = 0;i < CDS_RWLOCK_SLOTS;i++)
		rwlock_take(rwlock_word(rw, i), 2, "pthread_rwlock_wrlock");
	return 0;
}

int pthread_rwlock_trywrlock(pthread_rwlock_t *rw) {
	createModelIfNotExist();
	for (int i = 0;i < CDS_RWLOCK_SLOTS;i++)
		if (!rwlock_cas(rwlock_word(rw, i), 2, "pthread_rwlock_trywrlock")) {
			while (i-- > 0)
				cds_atomic_store32(rwlock_word(rw, i), 0, 3, "pthread_rwlock_trywrlock");
			return EBUSY;
		}
	return 0;
}

int pthread_rwlock_unlock(pthread_rwlock_t *rw) {
	uint32_t *own = rwlock_word(rw, rwlock_self());
	if (*own == 1) {
		cds_atomic_store32(own, 0, 3, "pthread_rwlock_unlock");
		return 0;
	}
	for (int i = 0;i < CDS_RWLOCK_SLOTS;i++)
		cds_atomic_store32(rwlock_word(rw, i), 0, 3, "pthread_rwlock_unlock");
	return 0;
}

int pthread_key_delete(pthread_key_t) {
	model_print("key_delete is called\n");
	return 0;
}

int pthread_cond_init(pthread_cond_t *p_cond, const pthread_condattr_t *attr) {
	cdsc::snapcondition_variable *v = new cdsc::snapcondition_variable();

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

int pthread_cond_timedwait(pthread_cond_t *p_cond,
													 pthread_mutex_t *p_mutex, const struct timespec *abstime) {
	ModelExecution *execution = model->get_execution();
	if ( !execution->getCondMap()->contains(p_cond) )
		pthread_cond_init(p_cond, NULL);
	if ( !execution->getMutexMap()->contains(p_mutex) )
		pthread_mutex_init(p_mutex, NULL);

	cdsc::snapcondition_variable *v = execution->getCondMap()->get(p_cond);
	cdsc::snapmutex *m = execution->getMutexMap()->get(p_mutex);

	uint64_t time = abstime->tv_sec * 1000000000 + abstime->tv_nsec;
	ModelAction * timed_wait = new ModelAction(ATOMIC_TIMEDWAIT, std::memory_order_seq_cst, v, (uint64_t) m);
	timed_wait->set_time(time);
	if (model->switch_thread(timed_wait) == ETIMEDOUT) {
		//model_print("thread %u wait timedout\n", thread_current_id());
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

int pthread_setname_np(pthread_t t, const char *name)
{
	ModelExecution *execution = model->get_execution();
	Thread *th = execution->get_pthread(t);

	if (th != NULL)
		return 0;

	return 1;
}
