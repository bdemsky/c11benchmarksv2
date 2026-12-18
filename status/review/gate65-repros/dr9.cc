// FN probe: atomic_ref load in T1 and a plain store in T2, unordered.
// Detected only if the plain store is scheduled first (atomic loads leave
// no read epoch for a later plain write to check).
#include <atomic>
#include <thread>
int x;
int main() {
	std::thread t1([] { (void)std::atomic_ref<int>(x).load(std::memory_order_relaxed); });
	std::thread t2([] { x = 5; });
	t1.join(); t2.join();
}
