// EXPECT: -x500 => Total executions: 500
// (once crashed in Fuzzer::selectWrite: division by zero after a false mo cycle
//  between the plain store and the CAS sharing its clock)
// Mixed plain/atomic_ref spin lock as in shadPS4 font.cpp:3758-3815
// (plain read of the lock word, atomic_ref CAS acq_rel to set the top bit,
// plain store to release). Three threads, one acquire/release each.
#include <atomic>
#include <thread>
#include <sched.h>
#include <cstdint>
#include <cstdio>
static uint32_t lock_word;   // plain object, accessed via atomic_ref
static int shared_counter;
static void worker() {
	for (;;) {
		const uint32_t lw = lock_word;               // plain read
		if ((int32_t)lw >= 0) {
			std::atomic_ref<uint32_t> ref(lock_word);
			uint32_t expected = lw;
			if (ref.compare_exchange_weak(expected, lw | 0x80000000u, std::memory_order_acq_rel))
				break;
		}
		sched_yield();
	}
	shared_counter++;
	lock_word = 0;                                    // plain release
}
int main() {
	lock_word = 0;
	std::thread a(worker), b(worker);
	a.join(); b.join();
	printf("counter=%d\n", shared_counter);
	return shared_counter == 2 ? 0 : 1;
}
