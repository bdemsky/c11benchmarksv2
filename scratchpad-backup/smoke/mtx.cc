#include <thread>
#include <mutex>
#include <condition_variable>
#include <cstdio>
#include <cassert>
std::mutex m; std::condition_variable cv; int ready = 0, counter = 0;
int main() {
  std::thread p([]{ for (int i=0;i<3;i++){ std::lock_guard<std::mutex> g(m); counter++; } { std::lock_guard<std::mutex> g(m); ready = 1; } cv.notify_one(); });
  std::thread c([]{ std::unique_lock<std::mutex> l(m); cv.wait(l, []{ return ready; }); printf("counter=%d\n", counter); });
  p.join(); c.join();
  return 0;
}
