// Repro attempt: counter protected by std::mutex, consumer waits on a
// std::condition_variable with a predicate (pattern of tracy Worker::Network/Exec).
#include <condition_variable>
#include <mutex>
#include <thread>
#include <cstdio>
struct W {
  int cnt = 0;
  bool stop = false;
  std::mutex m;
  std::condition_variable cv;
};
int main() {
  W w;                                   // lives on main's stack, like tracy::Worker
  std::thread prod([&] {
    for (int i = 0; i < 3; i++) { std::lock_guard<std::mutex> l(w.m); w.cnt++; w.cv.notify_one(); }
    std::lock_guard<std::mutex> l(w.m); w.stop = true; w.cv.notify_one();
  });
  std::thread cons([&] {
    for (;;) {
      std::unique_lock<std::mutex> l(w.m);
      w.cv.wait(l, [&] { return w.cnt > 0 || w.stop; });
      if (w.cnt == 0 && w.stop) break;
      w.cnt--;
    }
  });
  prod.join(); cons.join();
  printf("cnt=%d\n", w.cnt);
}
