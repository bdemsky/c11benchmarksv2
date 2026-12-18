// Many sequential short-lived threads in one execution.
#include <thread>
#include <atomic>
#include <stdio.h>
#include <stdlib.h>
#include <dirent.h>
std::atomic<int> c;
static int tasks() { int n = 0; DIR *d = opendir("/proc/self/task"); while (readdir(d)) n++; closedir(d); return n - 2; }
int main(int argc, char **argv) {
  int n = argc > 1 ? atoi(argv[1]) : 1000;
  for (int i = 0; i < n; i++) { std::thread t([] { c.fetch_add(1, std::memory_order_relaxed); }); t.join(); }
  fprintf(stderr, "done c=%d kernel_tasks=%d\n", c.load(), tasks());
  return 0;
}
