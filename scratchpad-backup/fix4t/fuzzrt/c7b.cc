// polling with a zero timeout: wait_for(lk, 0) releases the mutex natively, so the setter gets in
#include <mutex>
#include <condition_variable>
#include <thread>
#include <chrono>
#include <cstdio>
std::mutex m; std::condition_variable cv; bool ready;
int main(){ std::unique_lock<std::mutex> lk(m);
  std::thread t([]{ std::lock_guard<std::mutex> g(m); ready = true; cv.notify_one(); });
  long n = 0;
  while (!ready) { cv.wait_for(lk, std::chrono::nanoseconds(ZERO)); n++; }
  lk.unlock(); t.join(); fprintf(stderr, "done after %ld polls\n", n); return 0; }
