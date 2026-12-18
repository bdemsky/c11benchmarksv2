// FN probe: plain constructor write, an atomic store by the same thread,
// relaxed publication; the reader's atomic_ref load races with the plain write.
#include <atomic>
#include <thread>
struct S { int x; S() : x(5) {} };
std::atomic<S *> p{nullptr};
int main() {
	std::thread t1([] { S *s = new S; std::atomic_ref<int>(s->x).store(6, std::memory_order_relaxed); p.store(s, std::memory_order_relaxed); });
	std::thread t2([] { S *s = p.load(std::memory_order_relaxed); if (s) (void)std::atomic_ref<int>(s->x).load(std::memory_order_relaxed); });
	t1.join(); t2.join();
}
