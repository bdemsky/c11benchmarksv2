#include <thread>
#include <mutex>
#include <condition_variable>
#include <semaphore>
#include <atomic>
#include <cassert>
#include <chrono>
std::mutex m; std::condition_variable cv; int ready; std::counting_semaphore<8> sem(0); std::atomic<int> av{0}; int data;
int main(){
 std::thread a([]{ std::unique_lock<std::mutex> l(m); while(!ready) cv.wait_for(l, std::chrono::milliseconds(50)); data++; });
 std::thread b([]{ sem.acquire(); { std::lock_guard<std::mutex> l(m); data++; } });
 std::thread c([]{ av.wait(0); { std::lock_guard<std::mutex> l(m); data++; } });
 { std::lock_guard<std::mutex> l(m); ready=1; } cv.notify_all();
 sem.release(); av.store(1); av.notify_all();
 a.join(); b.join(); c.join(); assert(data==3); return 0; }
