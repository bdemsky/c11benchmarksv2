// C++: two sleeps through one library call site? and yield loop
#include <atomic>
#include <thread>
#include <chrono>
std::atomic<int> stop{0};
int main(){ std::thread t([]{ while (!stop.load()) { std::this_thread::sleep_for(std::chrono::milliseconds(1)); std::this_thread::yield(); } });
  stop.store(1); t.join(); return 0; }
