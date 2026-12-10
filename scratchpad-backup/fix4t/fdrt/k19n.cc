#include <atomic>
#include <thread>
#include <unistd.h>
std::atomic<int> a(0);
int main(){ std::thread t([]{ usleep(200000); a.store(1); }); a.wait(0); t.join(); return 0; }
