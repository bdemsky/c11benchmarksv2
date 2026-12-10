/**
 * @file mutex
 * @brief C++11 mutex interface header
 */

#ifndef __CXX_MUTEX__
#define __CXX_MUTEX__

#include <stdint.h>
#include "modeltypes.h"
#include "mymemory.h"
#include "mypthread.h"

namespace cdsc {
struct mutex_state {
	void *locked;	/* Thread holding the lock */
	thread_id_t alloc_tid;
	modelclock_t alloc_clock;
	int type;
	int lock_count;
	uint64_t word;	/* TruSt mode: the lock is an atomic word (0 free, 1 held) */
	uint64_t *wordp;	/* where the word lives: &word, or the user's
				   pthread_mutex_t, whose address is stable
				   across executions */
};

class mutex {
public:
	mutex(int type = PTHREAD_MUTEX_DEFAULT);
	~mutex() {}
	void lock();
	bool try_lock();
	void unlock();
	struct mutex_state * get_state() {return &state;}
	/** TruSt mode: keep the lock word at p (at least 8 bytes owned by
	 *  this mutex, e.g. the pthread_mutex_t it implements). */
	/** -g: the word is at p; init: the program initializes it
	 *  (pthread_mutex_init), else it is first used as it is */
	void set_word_location(void *p, bool init);

private:
	struct mutex_state state;
};

class snapmutex : public mutex {
public:
	snapmutex(int type = 0) : mutex(type)
	{ }
	SNAPSHOTALLOC
};
}
#endif	/* __CXX_MUTEX__ */
