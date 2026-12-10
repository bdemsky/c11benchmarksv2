// T1 reproducer: a program that re-executes itself once (as Google Benchmark
// does to disable ASLR) before creating its first thread.  Under C11Tester the
// re-executed image runs, but its stdout and the model summary are lost.
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <thread>
#include <unistd.h>
std::atomic<int> x{0};
int main(int argc, char **argv) {
  if (!getenv("REEXECED")) {
    setenv("REEXECED", "1", 1);
    execv(argv[0], argv);
  }
  fprintf(stderr, "stderr: after exec\n");
  std::thread t([] { x.store(1, std::memory_order_release); });
  int v = x.load(std::memory_order_acquire);
  t.join();
  printf("stdout: v=%d\n", v);
  return 0;
}
