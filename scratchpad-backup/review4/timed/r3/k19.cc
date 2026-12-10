#include <atomic>
#include <thread>
std::atomic<int> a(0);
int main(){ std::thread t([]{ a.store(1); }); a.wait(0); t.join(); return 0; }   // store, never notified
