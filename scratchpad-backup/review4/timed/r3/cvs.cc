// cv.wait_for status: both no_timeout (signalled) and timeout must be explored
#include <mutex>
#include <condition_variable>
#include <thread>
#include <chrono>
#include <cstdio>
std::mutex m; std::condition_variable cv; bool ready;
int main(){
  std::thread t([]{ std::lock_guard<std::mutex> g(m); ready = true; cv.notify_one(); });
  { std::unique_lock<std::mutex> lk(m);
    if (!ready) {
      auto st = cv.wait_for(lk, std::chrono::milliseconds(MS));
      dprintf(2, "OUT %s ready=%d\n", st == std::cv_status::timeout ? "timeout" : "no_timeout", (int)ready);
    } else dprintf(2, "OUT already\n");
  }
  t.join(); return 0; }
