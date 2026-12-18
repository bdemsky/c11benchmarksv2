// FP probe: plain reads by readers released to the RMW thread; also a
// failed CAS after acquire. No race.
#include <atomic>
#include <thread>
int x = 0; int sinka, sinkb;
std::atomic<int> done{0};
int main() {
	x = 1;
	std::thread a([] { sinka = x; done.fetch_add(1, std::memory_order_release); });
	std::thread b([] { sinkb = x; done.fetch_add(1, std::memory_order_release); });
	std::thread c([] { while (done.load(std::memory_order_acquire) != 2) std::this_thread::yield();
		std::atomic_ref<int>(x).fetch_add(1, std::memory_order_relaxed);
		int e = 42; std::atomic_ref<int>(x).compare_exchange_strong(e, 1, std::memory_order_relaxed); });
	a.join(); b.join(); c.join();
	return x == 2 ? 0 : 1;
}
