#include <thread>
#include <mutex>
#include <shared_mutex>
#include <condition_variable>
#include <atomic>
#include <cassert>
#include <chrono>
std::mutex m; std::condition_variable cv; std::shared_mutex sm; std::once_flag of;
int ready, val, inits; std::atomic<int> a;
int main(){
  std::thread t1([]{ std::unique_lock<std::mutex> l(m); cv.wait(l, []{ return ready; }); val++; });
  std::thread t2([]{ std::call_once(of, []{ inits++; }); std::shared_lock<std::shared_mutex> l(sm); a.fetch_add(1); });
  std::thread t3([]{ std::call_once(of, []{ inits++; }); std::unique_lock<std::shared_mutex> l(sm); a.fetch_add(1);
                     std::unique_lock<std::mutex> l2(m); cv.wait_for(l2, std::chrono::milliseconds(1), []{ return ready; }); });
  { std::lock_guard<std::mutex> l(m); ready = 1; } cv.notify_all();
  t1.join(); t2.join(); t3.join(); assert(val == 1 && inits == 1 && a == 2); return 0; }
