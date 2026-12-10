#include <atomic>
#include <thread>
#include <cstdio>
std::atomic<int> x; int main(){std::thread t([]{x.store(1,std::memory_order_release);}); t.join(); printf("%d\n",x.load());}
