// Three threads with conflicting namespace operations. Linux allows all 3! orders.
#include <fcntl.h>
#include <unistd.h>
#include <stdio.h>
#include <errno.h>
#include <thread>
int r1, r2, r3;
int main() {
  std::thread a([] { r1 = rename("a", "b"); });
  std::thread b([] { int fd = open("b", O_CREAT | O_EXCL | O_WRONLY, 0644); r2 = fd >= 0 ? 0 : errno; });
  std::thread c([] { r3 = unlink("a") ? errno : 0; });
  a.join(); b.join(); c.join();
  int fa = open("a", O_RDONLY), fb = open("b", O_RDONLY);
  char x = '-'; if (fb >= 0) { if (read(fb, &x, 1) != 1) x = '0'; }
  fprintf(stderr, "OUT rename=%d open=%d unlink=%d a=%d b=%c\n", r1, r2, r3, fa >= 0, fb >= 0 ? x : '-');
  return 0;
}
