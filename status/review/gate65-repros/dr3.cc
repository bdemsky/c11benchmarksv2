// New-detection probe: an atomic RMW after an unordered plain read races.
#include <atomic>
#include <thread>
int x; int sink;
std::atomic<int> go{0};
int main() {
	std::thread t1([] { sink = x; go.store(1, std::memory_order_relaxed); });
	std::thread t2([] { std::atomic_ref<int>(x).fetch_add(1, std::memory_order_relaxed); });
	t1.join(); t2.join();
}
