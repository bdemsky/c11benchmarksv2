// State carried between executions? Each execution: open (no close), append,
// read whole file, report fd and contents. Two threads race on the file.
#include <fcntl.h>
#include <unistd.h>
#include <stdio.h>
#include <string.h>
#include <assert.h>
#include <atomic>
#include <thread>
std::atomic<int> flag;
int main() {
  int fd = open("data", O_RDWR | O_APPEND);
  std::thread t([&] { write(fd, "t", 1); flag.store(1, std::memory_order_relaxed); });
  write(fd, "m", 1);
  int fd2 = open("log", O_CREAT | O_RDWR, 0644);   // never closed
  lseek(fd2, 0, SEEK_END);
  write(fd2, "z", 1);
  t.join();
  char buf[16] = {0};
  long n = pread(fd, buf, sizeof buf - 1, 0);
  long lsz = lseek(fd2, 0, SEEK_END);
  fprintf(stderr, "fd=%d fd2=%d n=%ld buf=%s logsize=%ld\n", fd, fd2, n, buf, lsz);
  assert(n == 4 && lsz == 1);
  return 0;
}
