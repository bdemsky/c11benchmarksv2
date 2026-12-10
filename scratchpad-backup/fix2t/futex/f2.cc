#include <semaphore>
#include <atomic>
#include <latch>
#include <thread>
#include <cassert>
#ifdef SEM
std::binary_semaphore s(0);
int main(){ std::thread t([&]{ s.release(); }); s.acquire(); t.join(); return 0; }
#elif defined(AW)
std::atomic<int> a(0);
int main(){ std::thread t([&]{ a.store(1); a.notify_one(); }); a.wait(0); assert(a.load()==1); t.join(); return 0; }
#elif defined(AWB)
std::atomic<bool> a(false);
int main(){ std::thread t([&]{ a.store(true); a.notify_all(); }); a.wait(false); assert(a.load()); t.join(); return 0; }
#elif defined(LATCH)
std::latch l(2);
int main(){ std::thread t([&]{ l.count_down(); }), u([&]{ l.count_down(); }); l.wait(); t.join(); u.join(); return 0; }
#elif defined(SEMT)
std::counting_semaphore<4> s(0);
int main(){ std::thread t([&]{ s.release(); }); while(!s.try_acquire_for(std::chrono::milliseconds(1))) ; t.join(); return 0; }
#endif
