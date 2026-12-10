// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x30 => Number of buggy executions: 0
// TIMEOUT: 60
// A wait_for polling loop on a future never ended in -g: every retry of
// libstdc++'s timed futex wait first sets the waiter bit with a fetch_or,
// which counted as a write, so the repeated timeout never blocked.  An RMW
// that writes the value it read no longer counts (as for spin loops).
#include <future>
#include <thread>
#include <cassert>
int main() {
	std::promise<int> p;
	std::future<int> f = p.get_future();
	std::thread t([&] { p.set_value(7); });
	while (f.wait_for(std::chrono::milliseconds(1)) != std::future_status::ready)
		;
	assert(f.get() == 7);
	t.join();
	return 0;
}
