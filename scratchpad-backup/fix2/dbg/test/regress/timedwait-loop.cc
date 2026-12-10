// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// condition_variable::wait_for in a retry loop (pthread_cond_clockwait):
// in -g it ran to the event bound (see timedwait-loop.c).
#include <thread>
#include <mutex>
#include <condition_variable>
#include <cassert>
#include <chrono>
std::mutex m; std::condition_variable cv; int ready; int data;
int main(){
 std::thread a([]{ std::unique_lock<std::mutex> l(m); while(!ready) cv.wait_for(l, std::chrono::milliseconds(50)); data++; });
 { std::lock_guard<std::mutex> l(m); ready=1; } cv.notify_all();
 a.join(); assert(data==1); return 0; }
