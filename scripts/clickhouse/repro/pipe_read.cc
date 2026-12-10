// T3 reproducer (ClickHouse TraceCollector shape): a worker thread blocks in
// read() on a pipe; the main thread writes one byte and joins.  Natively it
// always finishes.  Under C11Tester, read() is not modelled: if the worker is
// scheduled first it blocks the whole process in the kernel and no other
// model thread runs again (hang).
#include <atomic>
#include <cstdio>
#include <thread>
#include <unistd.h>
std::atomic<int> a{0};
int main() {
  int fd[2];
  if (pipe(fd) != 0) return 1;
  char got = 0;
  std::thread t([&] { if (read(fd[0], &got, 1) != 1) got = '?'; });
  for (int i = 0; i < 3; ++i) a.fetch_add(1);  // scheduling points before the write
  char c = 'x';
  if (write(fd[1], &c, 1) != 1) return 1;
  t.join();
  printf("got %c\n", got);
  return 0;
}
