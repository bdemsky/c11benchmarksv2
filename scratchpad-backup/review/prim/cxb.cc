#include <thread>
#include <semaphore>
#include <cassert>
std::counting_semaphore<8> sem(0); int data;
int main(){
 std::thread b([]{ sem.acquire(); data++; });
 sem.release(); b.join(); assert(data==1); return 0; }
