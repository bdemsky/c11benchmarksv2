#include <bthread/butex.h>
#include <atomic>
#include <cassert>
#include <thread>
int main(){
  auto w=bthread::butex_create_checked<std::atomic<int>>();
  w->store(0);
  std::thread t([&]{ w->store(1); bthread::butex_wake_all(w); });
  while(!w->load()) {
    int r=bthread::butex_wait(w,0,nullptr);
    assert(!r || errno==EAGAIN || errno==EINTR);
  }
  t.join();
  bthread::butex_destroy(w);
}
