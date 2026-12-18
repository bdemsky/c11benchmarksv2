// FN probe: atomic store, then a plain read by T1, then an unordered atomic
// store by T2 (atomic write vs earlier plain read).
#include <atomic>
#include <thread>
int x; int sink;
std::atomic<int> f{0};
int main() {
	std::atomic_ref<int>(x).store(1);
	std::thread t1([] { sink = x; });
	std::thread t2([] { std::atomic_ref<int>(x).store(2, std::memory_order_relaxed); });
	t1.join(); t2.join();
}
