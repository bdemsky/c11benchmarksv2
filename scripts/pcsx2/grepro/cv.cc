// -g repro candidate: one waiter on a condition variable, one notifier.
#include <mutex>
#include <condition_variable>
#include <thread>
#include <cstdio>
static std::mutex m;
static std::condition_variable cv;
static bool ready = false;
int main()
{
	std::thread t([] {
		std::unique_lock<std::mutex> l(m);
		while (!ready)
			cv.wait(l);
	});
	{
		std::lock_guard<std::mutex> g(m);
		ready = true;
	}
	cv.notify_one();
	t.join();
	std::puts("ok");
	return 0;
}
