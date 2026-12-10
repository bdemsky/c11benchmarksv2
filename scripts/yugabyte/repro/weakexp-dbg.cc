// Reduced from yb/util/thread_pool.cc (Worker::Execute / ThreadSubPoolBase::Shutdown):
// a worker takes a run token with weak_ptr::lock() while running a task; Shutdown
// drops the owner and busy-waits (sleep 1 ms) until weak_ptr::expired().
// With YB's prebuilt (uninstrumented) libc++, weak_ptr::lock() is out of line in
// libc++.so (__shared_weak_count::lock), so its refcount update is invisible to the model.
#include <atomic>
#include <chrono>
#include <cstdio>
#include <memory>
#include <thread>
std::shared_ptr<void> owner;
std::weak_ptr<void> token;
std::atomic<bool> started{false};
int main() {
  std::thread warmup([] {});            // the model is running from here on
  warmup.join();
  owner = std::make_shared<int>();      // created under the model (YB: ThreadSubPool ctor)
  token = owner;
  std::thread worker([] {
    auto run = token.lock();
    printf("worker: after lock use_count=%ld\n", run.use_count());
    started.store(true);
  });                                    // run released here
  while (!started.load()) std::this_thread::sleep_for(std::chrono::milliseconds(1));
  std::weak_ptr<void> w = std::exchange(owner, nullptr);
  long spins = 0; printf("main: after exchange use_count=%ld\n", w.use_count());
  while (!w.expired()) { std::this_thread::sleep_for(std::chrono::milliseconds(1)); if (++spins == 100000) { printf("still not expired after %ld polls\n", spins); return 1; } }
  worker.join();
  printf("expired after %ld polls\n", spins);
}
