// Reduced from yb/util/debug/long_operation_tracker.cc (LongOperationTrackerHelper::Execute):
// a background thread waits on a condvar with a long timeout and a predicate;
// main does a little work and then stops it.
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <mutex>
#include <thread>
std::mutex m; std::condition_variable cv; std::atomic<bool> stop{false};
int main() {
  std::thread t([] {
    while (!stop.load(std::memory_order_acquire)) {
      std::unique_lock<std::mutex> lk(m);
      cv.wait_for(lk, std::chrono::seconds(10), [] { return stop.load(std::memory_order_acquire); });
    }
  });
  std::atomic<int> work{0};
  for (int i = 0; i < 100; i++) work.fetch_add(1, std::memory_order_relaxed);
  { std::lock_guard<std::mutex> g(m); stop.store(true, std::memory_order_release); }
  cv.notify_all();
  t.join();
  printf("done %d\n", work.load());
}
