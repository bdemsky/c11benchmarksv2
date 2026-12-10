// EXPECT: -x200 => Number of buggy executions: 0
// EXPECT: -g => Number of buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
/* A function-local static whose first initialisation throws: the guard is
 * released by __cxa_guard_abort and the next caller initialises it.  Each
 * thread's get() returns only after a successful initialisation, which
 * happens before the return (no race on v, exactly one success). */
#include <atomic>
#include <cassert>
#include <thread>
std::atomic<int> attempts{0};
struct Obj {
	long v;
	Obj() {
		if (attempts.fetch_add(1, std::memory_order_relaxed) == 0)
			throw 1;
		v = 42;
	}
};
static Obj &get() { static Obj o; return o; }
static long use() {
	for (;;) {
		try { return get().v; } catch (int) { }
	}
}
long r1, r2;
int main() {
	std::thread a([] { r1 = use(); });
	std::thread b([] { r2 = use(); });
	a.join(); b.join();
	assert(r1 == 42 && r2 == 42);
	assert(attempts.load() == 2);
	return 0;
}
