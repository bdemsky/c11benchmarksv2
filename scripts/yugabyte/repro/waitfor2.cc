// Reduced from yb/util/thread_pool.cc Worker::PopTask: an idle worker holds the mutex
// across loop iterations and only releases it inside cond.wait_for(idle_timeout).
// Another thread must take the mutex to hand it a task.
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <mutex>
#include <thread>
std::mutex m; std::condition_variable cv; bool have_task = false;
int main() {
  std::thread worker([] {
    std::unique_lock<std::mutex> lk(m);
    for (;;) {
      bool timeout = cv.wait_for(lk, std::chrono::seconds(15)) == std::cv_status::timeout;
      (void)timeout;
      if (have_task) return;        // got work
      // (YB: exits on timeout only if still registered as waiting; here: keep waiting)
    }
  });
  { std::lock_guard<std::mutex> g(m); have_task = true; }
  cv.notify_one();
  worker.join();
  printf("done\n");
}
