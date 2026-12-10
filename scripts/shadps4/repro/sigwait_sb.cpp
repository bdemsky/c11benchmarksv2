// Store-buffering pattern of shadPS4 posix_sigwait (exception.cpp:513-529)
// vs Pthread::QueueSignal (pthread.cpp:934-943), reduced to one waiter and one
// sender.  ORD selects the memory order of the four accesses (default: the
// program's release/acquire).  Build with -DORD=std::memory_order_seq_cst for
// the control.
#include <atomic>
#include <semaphore>
#include <thread>
#include <cstdio>
#ifndef ORD
#define ST std::memory_order_release
#define LD std::memory_order_acquire
#else
#define ST ORD
#define LD ORD
#endif
static std::atomic<unsigned> pending{0};
static std::atomic<bool> in_sigwait{false};
static std::counting_semaphore<2> sema{0};
static void waiter() {
	in_sigwait.store(true, ST);                 // exception.cpp:514
	for (;;) {
		unsigned c = pending.load(LD);            // FindPendingSignal
		if (c != 0 && pending.compare_exchange_weak(c, c - 1, std::memory_order_acq_rel))
			break;                                  // ConsumeSignal
		sema.acquire();                           // exception.cpp:528
	}
	in_sigwait.store(false, ST);
}
static void sender() {
	pending.fetch_add(1, ST);                   // pthread.cpp:938
	if (in_sigwait.load(LD))                    // pthread.cpp:940
		sema.release();
}
int main() {
	std::thread w(waiter), s(sender);
	w.join(); s.join();
	printf("ok\n");
	return 0;
}
