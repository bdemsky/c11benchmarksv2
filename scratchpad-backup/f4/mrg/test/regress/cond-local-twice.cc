// EXPECT: -g => TruSt: complete executions: 4
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x50 => Number of buggy executions: 0
// TIMEOUT: 60
// -g: a function with a local std::condition_variable and std::mutex
// (static initializers, no pthread_*_init) called twice: the second
// round's first use reset the words with a plain store, and every
// execution blocked.  A first use without init now leaves the words as
// they are (the program's initializing stores, or the state the previous
// life left); a store by whichever thread used it first would not happen
// before the other threads' first accesses (two holders of the mutex).
#include <mutex>
#include <condition_variable>
#include <thread>
__attribute__((noinline)) void once_(){
  std::mutex m; std::condition_variable cv; bool go = false;
  std::thread t([&]{ std::lock_guard<std::mutex> g(m); go = true; cv.notify_one(); });
  { std::unique_lock<std::mutex> lk(m); cv.wait(lk, [&]{ return go; }); }
  t.join();
}
int main(){ once_(); once_(); return 0; }
