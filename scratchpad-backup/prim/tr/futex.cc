// futex -*- C++ -*-

// Copyright (C) 2015-2019 Free Software Foundation, Inc.
//
// This is a reimplementation of libstdc++-v3/src/c++11/futex.cc.

#include <bits/atomic_futex.h>
#ifdef _GLIBCXX_HAS_GTHREADS
#if defined(_GLIBCXX_HAVE_LINUX_FUTEX) && ATOMIC_INT_LOCK_FREE > 1
#include <chrono>
#include <climits>
#include <syscall.h>
#include <unistd.h>
#include <sys/time.h>
#include <errno.h>
#include <debug/debug.h>

#include <linux/futex.h>
#include <sys/syscall.h>
#include <time.h>


/* std::future/promise, std::call_once etc. wait in libstdc++'s
 * __atomic_futex_unsigned: the waiter sets the waiter bit, then waits on
 * the word while it holds the value it saw; the notifier exchanges the
 * word and wakes all waiters if the bit was set.  These are libstdc++'s
 * out-of-line parts, which issue the futex system calls; they go to the
 * model's futex (sysfutex.cc), which handles both modes: in fuzzing mode
 * a wait queue whose wake cannot fall between the waiter's check and its
 * wait, in -g an acquire load of the word that blocks the thread (a later
 * store revisits it), or times out if the call has a timeout (a timeout
 * that repeats the thread's previous one with no write in between blocks
 * instead).
 *
 * The earlier version read the word with a plain load, made a fresh
 * condition variable for every wait and waited on it without holding its
 * mutex, and returned at once for timed waits: false deadlocks in both
 * modes, and in -g a wait_for loop that never ended. */
namespace std _GLIBCXX_VISIBILITY(default)
{
	_GLIBCXX_BEGIN_NAMESPACE_VERSION

	static bool futex_wait_abs(unsigned *__addr, unsigned __val, bool __has_timeout,
														 chrono::seconds __s, chrono::nanoseconds __ns, bool realtime)
	{
		struct timespec ts, *tp = NULL;
		if (__has_timeout) {
			if (__s.count() < 0)
				return false;
			ts.tv_sec = (time_t)__s.count();
			ts.tv_nsec = (long)__ns.count();
			tp = &ts;
		}
		int op = FUTEX_WAIT_BITSET | FUTEX_PRIVATE_FLAG | (realtime ? FUTEX_CLOCK_REALTIME : 0);
		long r = syscall(SYS_futex, __addr, op, __val, tp, NULL, FUTEX_BITSET_MATCH_ANY);
		return !(r == -1 && errno == ETIMEDOUT);
	}

	bool
	__atomic_futex_unsigned_base::_M_futex_wait_until(unsigned *__addr, unsigned __val,
		bool __has_timeout, chrono::seconds __s, chrono::nanoseconds __ns)
	{
		return futex_wait_abs(__addr, __val, __has_timeout, __s, __ns, true);
	}

	bool
	__atomic_futex_unsigned_base::_M_futex_wait_until_steady(unsigned *__addr, unsigned __val,
		bool __has_timeout, chrono::seconds __s, chrono::nanoseconds __ns)
	{
		return futex_wait_abs(__addr, __val, __has_timeout, __s, __ns, false);
	}

	void
	__atomic_futex_unsigned_base::_M_futex_notify_all(unsigned* __addr)
	{
		syscall(SYS_futex, __addr, FUTEX_WAKE | FUTEX_PRIVATE_FLAG, INT_MAX, NULL, NULL, 0);
	}

	_GLIBCXX_END_NAMESPACE_VERSION
}
#endif	// defined(_GLIBCXX_HAVE_LINUX_FUTEX) && ATOMIC_INT_LOCK_FREE > 1
#endif	// _GLIBCXX_HAS_GTHREADS
