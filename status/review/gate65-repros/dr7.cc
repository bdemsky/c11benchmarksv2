// FN probe: plain init by T1, atomic store by T2 (synchronized with T1),
// then T3 reaches the object through a relaxed load and loads x atomically:
// T3's load is unordered with T1's plain init (a data race in C++20).
#include <atomic>
#include <thread>
struct S { int x; S() : x(5) {} };
std::atomic<S *> p{nullptr}, q{nullptr};
int main() {
	std::thread t1([] { p.store(new S, std::memory_order_release); });
	std::thread t2([] { S *s; while (!(s = p.load(std::memory_order_acquire))) std::this_thread::yield();
		std::atomic_ref<int>(s->x).store(6, std::memory_order_relaxed);
		q.store(s, std::memory_order_relaxed); });
	std::thread t3([] { S *s = q.load(std::memory_order_relaxed);
		if (s) (void)std::atomic_ref<int>(s->x).load(std::memory_order_relaxed); });
	t1.join(); t2.join(); t3.join();
}
