// FP probe: plain init, release publication, then a chain of atomic
// stores/loads through atomic_ref by threads that all synchronize. No race.
#include <atomic>
#include <thread>
struct S { int x; S() : x(5) {} };
std::atomic<S *> p{nullptr};
std::atomic<int> f{0};
int main() {
	std::thread t1([] { S *s = new S; p.store(s, std::memory_order_release); });
	std::thread t2([] { S *s; while (!(s = p.load(std::memory_order_acquire))) std::this_thread::yield();
		std::atomic_ref<int>(s->x).store(7, std::memory_order_relaxed);
		std::atomic_ref<int>(s->x).fetch_add(1, std::memory_order_relaxed);
		f.store(1, std::memory_order_release); });
	std::thread t3([] { S *s; while (!(s = p.load(std::memory_order_acquire))) std::this_thread::yield();
		(void)std::atomic_ref<int>(s->x).load(std::memory_order_relaxed);
		int e = 3; std::atomic_ref<int>(s->x).compare_exchange_strong(e, 4);
		std::atomic_ref<int>(s->x).fetch_add(1);
	});
	t1.join(); t2.join(); t3.join();
}
