#include <thread>
#include <mutex>
#include <shared_mutex>
#include <atomic>
#include <cassert>
std::shared_mutex sm; std::once_flag of; int inits; std::atomic<int> a;
int main(){
  std::thread t2([]{ std::call_once(of, []{ inits++; }); std::shared_lock<std::shared_mutex> l(sm); a.fetch_add(1); });
  std::thread t3([]{ std::call_once(of, []{ inits++; }); std::unique_lock<std::shared_mutex> l(sm); a.fetch_add(1); });
  t2.join(); t3.join(); assert(inits == 1 && a == 2); return 0; }
