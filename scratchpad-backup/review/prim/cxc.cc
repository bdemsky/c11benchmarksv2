#include <thread>
#include <atomic>
#include <cassert>
std::atomic<int> av{0}; int data;
int main(){
 std::thread c([]{ av.wait(0); data++; });
 av.store(1); av.notify_all(); c.join(); assert(data==1); return 0; }
