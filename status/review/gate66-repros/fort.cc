// Fortified read/pread on a proxied descriptor (build with -D_FORTIFY_SOURCE=2).
// Expect: pread n=2, read m=2 (file "data" contains "AB").
#include <fcntl.h>
#include <unistd.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc, char **argv) {
  size_t len = argc > 1 ? atoi(argv[1]) : 2;   // not a compile-time constant
  int fd = open("data", O_RDWR);
  char buf[4] = {0};
  long n = pread(fd, buf, len, 0);
  char buf2[4] = {0};
  long m = read(fd, buf2, len);
  fprintf(stderr, "pread n=%ld [%.2s] read m=%ld [%.2s]\n", n, buf, m, buf2);
  close(fd);
  return 0;
}
