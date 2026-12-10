// std::mutex (constexpr ctor, no pthread_mutex_init) whose first operation is
// try_lock, as AdjustVol() does on a freshly opened port (audioout.cpp:208).
#include <mutex>
#include <thread>
#include <cstdio>
static std::mutex m;
int main() {
	std::thread t([] {
		std::unique_lock l{m, std::try_to_lock};
		printf("owns=%d\n", (int)l.owns_lock());
	});
	t.join();
	return 0;
}
