// T2 reproducer (ClickHouse): libc++abi's __cxa_guard_acquire records the
// initialising thread's kernel TID (gettid) and aborts with "recursive
// initialization" if the same TID asks again while the guard is held.  Two
// model threads that race into the same function-local static abort under
// C11Tester in some executions; natively the program never aborts.
// Build: clang++ -stdlib=libc++ (libc++abi) with CDSPass, see status file.
#include <atomic>
#include <cstdio>
#include <thread>
#include <unistd.h>
#include <sys/syscall.h>
std::atomic<int> spin{0};
struct Slow {
  int v;
  Slow() {
    // give the other thread a chance to reach the guard while it is held
    for (int i = 0; i < 3; ++i) spin.fetch_add(1, std::memory_order_relaxed);
    v = 42;
  }
};
int get() { static Slow s; return s.v; }
int main() {
  std::thread a([] { printf("a tid %ld\n", (long)syscall(SYS_gettid)); get(); });
  std::thread b([] { printf("b tid %ld\n", (long)syscall(SYS_gettid)); get(); });
  a.join();
  b.join();
  printf("main tid %ld v=%d\n", (long)syscall(SYS_gettid), get());
}
