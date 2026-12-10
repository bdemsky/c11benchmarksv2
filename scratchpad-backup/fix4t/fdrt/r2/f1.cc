#include <future>
#include <thread>
#include <cassert>
int main(){ std::promise<int> p; std::future<int> f = p.get_future();
  std::thread t([&]{ p.set_value(7); });
#ifdef TIMED
  while (f.wait_for(std::chrono::milliseconds(1)) != std::future_status::ready) ;
#endif
  assert(f.get()==7); t.join(); return 0; }
