#include <time.h>
#include <unistd.h>
#include <sys/param.h>

#include <errno.h>
#include <dlfcn.h>
#include <sys/time.h>
#include <sys/syscall.h>
#include "action.h"
#include "model.h"
#include "execution.h"
#include "trust.h"
#include "threads-model.h"

extern "C" {
int nanosleep(const struct timespec *rqtp, struct timespec *rmtp);
int clock_nanosleep(clockid_t clk, int flags, const struct timespec *rqtp, struct timespec *rmtp);
}

int model_nanosleep(const struct timespec *rqtp, struct timespec *rmtp);

/* ------------------------------------------------------------------ */
/* Clocks.  The program's clocks are virtual in both modes.  -g
 * (TrustDriver::virtualTime): read on the real clock, a time that depends
 * on the physical schedule could change what a replayed thread does.
 * Fuzzing (ModelExecution::vclock): so that timed waits and sleeps
 * respect the program's deadlines.  The runtime's deadlines and sleeps use
 * model_now_ns (the same virtual time); its statistics use the real clock
 * (model_clock_gettime). */
/* ------------------------------------------------------------------ */

typedef int (*clock_gettime_t)(clockid_t, struct timespec *);

int model_clock_gettime(clockid_t clk, struct timespec *tp)
{
	static clock_gettime_t real = NULL;
	if (real == NULL)
		real = (clock_gettime_t)dlsym(RTLD_NEXT, "clock_gettime");
	if (real == NULL)
		return syscall(SYS_clock_gettime, clk, tp);
	return real(clk, tp);
}

uint64_t model_now_ns(clockid_t clk)
{
	if (trust && model && thread_current() != NULL)
		return trust->virtualTime(thread_current_id(), clk, true);
	if (model && !trust && model->get_execution())
		return model->get_execution()->vclock(clk);
	struct timespec t;
	model_clock_gettime(clk, &t);
	return (uint64_t)t.tv_sec * 1000000000 + t.tv_nsec;
}

/** Is the caller a model thread (rather than the model itself, or code
 *  that runs before the model exists)?  Its clocks are virtual. */
static bool virtual_clock()
{
	return model && !GET_MODEL_FLAG && thread_current() != NULL;
}

/** Fuzzing mode: a thread retrying until deadline (virtual monotonic
 *  ns) sleeps part of the time left, so that time can pass when every
 *  other thread is blocked (a yield would keep it runnable, and the clock
 *  would crawl at 1 us per action). */
void model_retry_pause(uint64_t deadline)
{
	uint64_t now = model_now_ns(CLOCK_MONOTONIC);
	uint64_t rem = deadline > now ? deadline - now : 0;
	uint64_t slice = rem / 4 + 1000;
	if (slice > rem)
		slice = rem;
	struct timespec ts = { (time_t)(slice / 1000000000), (long)(slice % 1000000000) };
	Thread *me = thread_current();
	if (me != NULL)
		me->retry_pause = true;
	model_nanosleep(&ts, NULL);
	if (me != NULL)
		me->retry_pause = false;
}

/** The program reads clk (virtual_clock()): -g's graph clock, or fuzzing
 *  mode's virtual clock. */
static uint64_t program_clock(clockid_t clk)
{
	if (trust)
		return trust->virtualTime(thread_current_id(), clk);
	return model->get_execution()->vclock_read(clk);
}

extern "C" int clock_gettime(clockid_t clk, struct timespec *tp)
{
	if (tp == NULL || !virtual_clock())
		return model_clock_gettime(clk, tp);
	uint64_t t = program_clock(clk);
	tp->tv_sec = t / 1000000000;
	tp->tv_nsec = t % 1000000000;
	return 0;
}

extern "C" int gettimeofday(struct timeval *tv, void *tz)
{
	if (!virtual_clock()) {
		typedef int (*gtod_t)(struct timeval *, void *);
		static gtod_t real = NULL;
		if (real == NULL)
			real = (gtod_t)dlsym(RTLD_NEXT, "gettimeofday");
		return real(tv, tz);
	}
	if (tv != NULL) {
		uint64_t t = program_clock(CLOCK_REALTIME);
		tv->tv_sec = t / 1000000000;
		tv->tv_usec = (t % 1000000000) / 1000;
	}
	return 0;
}

extern "C" time_t time(time_t *tloc)
{
	struct timespec ts;
	if (virtual_clock())
		clock_gettime(CLOCK_REALTIME, &ts);
	else
		model_clock_gettime(CLOCK_REALTIME, &ts);
	if (tloc != NULL)
		*tloc = ts.tv_sec;
	return ts.tv_sec;
}

/* C11's clock (review round 3, finding 26: it read the real clock, which
 * lags behind the virtual one once the program has slept). */
extern "C" int timespec_get(struct timespec *ts, int base)
{
	if (base != TIME_UTC)
		return 0;
	if (virtual_clock())
		clock_gettime(CLOCK_REALTIME, ts);
	else
		model_clock_gettime(CLOCK_REALTIME, ts);
	return base;
}

unsigned int sleep(unsigned int seconds)
{
	/* https://code.woboq.org/userspace/glibc/sysdeps/posix/sleep.c.html */
	const unsigned int max
		= (unsigned int) (((unsigned long int) (~((time_t) 0))) >> 1);

	TRUST_SITE();
	trust_sleep_point("sleep (repeated)");
	struct timespec ts = { 0, 0 };
	do {
		if (sizeof (ts.tv_sec) <= sizeof (seconds)) {
			/* Since SECONDS is unsigned assigning the value to .tv_sec can
			   overflow it.  In this case we have to wait in steps.  */
			ts.tv_sec += MIN (seconds, max);
			seconds -= (unsigned int) ts.tv_sec;
		} else {
			ts.tv_sec = (time_t) seconds;
			seconds = 0;
		}

		model_nanosleep(&ts, &ts);
	} while (seconds > 0);

	return 0;
}

int usleep(useconds_t useconds)
{
	/* https://code.woboq.org/userspace/glibc/sysdeps/posix/usleep.c.html */
	struct timespec ts = {
		.tv_sec = (long int) (useconds / 1000000),
		.tv_nsec = (long int) (useconds % 1000000) * 1000l,
	};
	TRUST_SITE();
	trust_sleep_point("usleep (repeated)");
	return model_nanosleep(&ts, NULL);
}

int nanosleep(const struct timespec *rqtp, struct timespec *rmtp)
{
	TRUST_SITE();
	trust_sleep_point("nanosleep (repeated)");
	return model_nanosleep(rqtp, rmtp);
}

/* An absolute sleep sleeps for the time left (the model's sleep is
 * relative). */
int clock_nanosleep(clockid_t clk, int flags, const struct timespec *rqtp, struct timespec *rmtp)
{
	TRUST_SITE();
	trust_sleep_point("clock_nanosleep (repeated)");
	struct timespec rel = *rqtp;
	if (flags & TIMER_ABSTIME) {
		struct timespec now;
		clock_gettime(clk, &now);	/* the program's clock */
		int64_t d = (int64_t)model_ts_ns(rqtp) - (int64_t)model_ts_ns(&now);
		if (d < 0)
			d = 0;
		rel.tv_sec = d / 1000000000;
		rel.tv_nsec = d % 1000000000;
		rmtp = NULL;
	}
	return model_nanosleep(&rel, rmtp);
}

/** The model's sleep: a THREAD_SLEEP action (also used by poll, epoll.cc). */
int model_nanosleep(const struct timespec *rqtp, struct timespec *rmtp)
{
	if (model) {
		uint64_t time = model_ts_ns(rqtp);
		uint64_t lcurrtime = model_now_ns(CLOCK_MONOTONIC);
		model->switch_thread(new ModelAction(THREAD_SLEEP, std::memory_order_seq_cst, time, lcurrtime));
		if (trust && thread_current() != NULL)	/* -g: the sleeper's clock moves on */
			trust->timePasses(thread_current_id(), model_ns_add(lcurrtime, time));
		if (rmtp != NULL)	/* slept the whole time (nothing interrupts) */
			rmtp->tv_sec = rmtp->tv_nsec = 0;
		return 0;
	}
	/* before the model exists the program's clocks are the real ones:
	 * sleep for real (review round 3, finding 28: it took no time) */
	return syscall(SYS_nanosleep, rqtp, rmtp);
}
