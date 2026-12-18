// New-detection probe: a failed CAS reading an unordered plain write races.
#include <atomic>
#include <thread>
int x;
int main() {
	std::thread t1([] { x = 5; });
	std::thread t2([] { int e = 99; std::atomic_ref<int>(x).compare_exchange_strong(e, 1, std::memory_order_relaxed); });
	t1.join(); t2.join();
}
