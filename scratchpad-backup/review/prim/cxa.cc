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
