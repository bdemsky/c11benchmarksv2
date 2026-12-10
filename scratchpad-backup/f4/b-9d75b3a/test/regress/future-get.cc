// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x100 => Number of buggy executions: 0
// std::future/promise wait in libstdc++'s __atomic_futex_unsigned, whose
// out-of-line futex calls futex.cc replaces.  They read the word with a
// plain load and waited on a fresh condition variable without its mutex:
// false deadlocks in both modes.  They now go to the model's futex.
#include <future>
#include <thread>
#include <cassert>
int main() {
	std::promise<int> p;
	std::future<int> f = p.get_future();
	std::thread t([&] { p.set_value(7); });
	assert(f.get() == 7);
	t.join();
	return 0;
}
