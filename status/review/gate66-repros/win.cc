// File descriptor opened before a window, shared offset via dup, read in two
// threads inside the window. Linux: one thread gets A, the other B; offset 2.
#include <fcntl.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
#include <atomic>
#include <thread>
std::atomic<int> x;
int main() {
  int fd = open("data", O_RDONLY);
  int fd2 = dup(fd);
  x.store(1, std::memory_order_relaxed);
  x.store(2, std::memory_order_relaxed);
  char a = 0, b = 0;
  std::thread t([&] { if (read(fd2, &b, 1) != 1) b = '?'; });
  if (read(fd, &a, 1) != 1) a = '?';
  t.join();
  off_t pos = lseek(fd, 0, SEEK_CUR);
  fprintf(stderr, "OUT a=%c b=%c pos=%ld\n", a, b, (long)pos);
  assert(a != b && pos == 2);
  return 0;
}
