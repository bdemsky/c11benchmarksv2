#include <thread>
#include <mutex>
#include <condition_variable>
#include <cassert>
#include <chrono>
std::mutex m; std::condition_variable cv;
int ready;
int main(){
  std::thread t3([]{ std::unique_lock<std::mutex> l2(m); cv.wait_for(l2, std::chrono::milliseconds(1), []{ return ready; }); });
  { std::lock_guard<std::mutex> l(m); ready = 1; } cv.notify_all();
  t3.join(); return 0; }
