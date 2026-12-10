// Plain std::condition_variable wait/notify; crashes under C11TESTER=-g
// (ModelExecution::should_wake_up(NULL) from wake_up_sleeping_actions).
#include <condition_variable>
#include <mutex>
#include <thread>
#include <cstdio>
static std::mutex m;
static std::condition_variable cv;
static bool ready = false;
int main() {
	std::thread t([] {
		std::unique_lock l{m};
		cv.wait(l, [] { return ready; });
	});
	{
		std::lock_guard l{m};
		ready = true;
	}
	cv.notify_all();
	t.join();
	printf("ok\n");
	return 0;
}
