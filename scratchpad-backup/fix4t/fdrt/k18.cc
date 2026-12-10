#include <future>
#include <thread>
#include <atomic>
#include <mutex>
#include <shared_mutex>
#include <condition_variable>
#include <semaphore>
#include <latch>
#include <stdexcept>
#include <cassert>
#include <chrono>
using namespace std::chrono_literals;
#if T==1  // async + get
int main(){ auto f = std::async(std::launch::async, []{ return 5; }); assert(f.get()==5); return 0; }
#elif T==2 // shared_future, two waiters
int main(){ std::promise<int> p; std::shared_future<int> f = p.get_future().share();
  std::thread a([f]{ assert(f.get()==3); }), b([f]{ assert(f.get()==3); }); p.set_value(3); a.join(); b.join(); return 0; }
#elif T==3 // exception through future
int main(){ std::promise<int> p; auto f = p.get_future(); std::thread t([&]{ try { throw std::runtime_error("x"); } catch(...) { p.set_exception(std::current_exception()); } });
  bool got=false; try { f.get(); } catch (std::runtime_error&) { got=true; } assert(got); t.join(); return 0; }
#elif T==4 // call_once raced
std::once_flag o; int v;
int main(){ std::thread a([]{ std::call_once(o, []{ v++; }); assert(v==1); }), b([]{ std::call_once(o, []{ v++; }); assert(v==1); }); a.join(); b.join(); assert(v==1); return 0; }
#elif T==5 // packaged_task
int main(){ std::packaged_task<int()> pt([]{ return 9; }); auto f = pt.get_future(); std::thread t(std::move(pt)); assert(f.get()==9); t.join(); return 0; }
#elif T==6 // wait_until loop
int main(){ std::promise<void> p; auto f = p.get_future(); std::thread t([&]{ p.set_value(); });
  while (f.wait_until(std::chrono::steady_clock::now()+2ms) != std::future_status::ready) ; f.get(); t.join(); return 0; }
#elif T==7 // atomic wait/notify lost wakeup: store without notify under condition
std::atomic<int> a(0), w(0);
int main(){ std::thread t([]{ a.store(1); if (w.load()) a.notify_one(); }); w.store(1); a.wait(0); t.join(); return 0; }
#elif T==8 // semaphore try_acquire_for bounded retry gives up
std::counting_semaphore<4> s(0);
int main(){ std::thread t([]{ s.release(); }); bool ok=false; for (int i=0;i<3 && !ok;i++) ok = s.try_acquire_for(1ms); t.join(); if(!ok) s.acquire(); return 0; }
#elif T==9 // shared_mutex readers/writer
std::shared_mutex m; int d;
int main(){ std::thread a([]{ std::shared_lock l(m); int x=d; (void)x; }), b([]{ std::unique_lock l(m); d=1; }); { std::shared_lock l(m); int y=d; (void)y; } a.join(); b.join(); return 0; }
#elif T==10 // timed_mutex try_lock_for
std::timed_mutex m; int d;
int main(){ std::thread a([]{ if (m.try_lock_for(5ms)) { d++; m.unlock(); } }); m.lock(); d++; m.unlock(); a.join(); return 0; }
#elif T==11 // cv wait_for with predicate
std::mutex m; std::condition_variable cv; bool ready;
int main(){ std::thread a([]{ { std::lock_guard l(m); ready=true; } cv.notify_one(); }); { std::unique_lock l(m); while(!cv.wait_for(l, 10ms, []{return ready;})) ; } a.join(); return 0; }
#elif T==12 // cv_any wait_until
std::shared_mutex m; std::condition_variable_any cv; bool ready;
int main(){ std::thread a([]{ { std::lock_guard l(m); ready=true; } cv.notify_all(); }); { std::unique_lock l(m); cv.wait_until(l, std::chrono::steady_clock::now()+1s, []{return ready;}); } a.join(); return 0; }
#elif T==13 // latch + async deferred + wait_for on deferred
int main(){ std::latch l(1); auto f = std::async(std::launch::async, [&]{ l.wait(); return 1; }); assert(f.wait_for(0ms)!=std::future_status::deferred); l.count_down(); assert(f.get()==1); return 0; }
#elif T==14 // atomic wait/notify_all two waiters
std::atomic<int> a(0);
int main(){ std::thread x([]{ a.wait(0); }), y([]{ a.wait(0); }); a.store(1); a.notify_all(); x.join(); y.join(); return 0; }
#elif T==15 // real lost wakeup: notify before store
std::atomic<int> a(0);
int main(){ std::thread t([]{ a.notify_one(); a.store(1,std::memory_order_relaxed); }); a.wait(0); t.join(); return 0; }
#elif T==16 // binary_semaphore ping-pong
std::binary_semaphore p(0), q(0); int d;
int main(){ std::thread t([]{ p.acquire(); d++; q.release(); }); d++; p.release(); q.acquire(); assert(d==2); t.join(); return 0; }
#elif T==17 // promise broken
int main(){ std::future<int> f; { std::promise<int> p; f = p.get_future(); std::thread t([q=std::move(p)]() mutable {}); t.join(); } bool got=false; try { f.get(); } catch (std::future_error&) { got=true; } assert(got); return 0; }
#elif T==18 // timed shared mutex
std::shared_timed_mutex m; int d;
int main(){ std::thread a([]{ if (m.try_lock_shared_for(5ms)) { int x=d; (void)x; m.unlock_shared(); } }); if (m.try_lock_for(5ms)) { d++; m.unlock(); } a.join(); return 0; }
#endif
