// a function with a local std::condition_variable, called twice
#include <mutex>
#include <condition_variable>
#include <thread>
#include <cstdio>
__attribute__((noinline)) void once_(){
  std::mutex m; std::condition_variable cv; bool go = false;
  std::thread t([&]{ std::lock_guard<std::mutex> g(m); go = true; cv.notify_one(); });
  { std::unique_lock<std::mutex> lk(m); cv.wait(lk, [&]{ return go; }); }
  t.join();
}
int main(){ for (int i = 0; i < ROUNDS; i++) once_(); dprintf(2, "OUT done\n"); return 0; }
