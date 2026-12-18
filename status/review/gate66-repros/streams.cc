// C++ streams and mkstemp under --file-proxy. Expect a proxy stop or Linux
// results; never silent host access or stale proxy state.
#include <fstream>
#include <string>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
int main(int argc, char **argv) {
  char m = argv[1][0];
  if (m == 'i') {      // proxy write, then read back with ifstream
    int fd = open("data", O_WRONLY | O_TRUNC);
    write(fd, "XY", 2); close(fd);
    std::ifstream in("data"); std::string s; in >> s;
    fprintf(stderr, "ifstream read [%s] (Linux: [XY])\n", s.c_str());
  } else if (m == 'o') {
    { std::ofstream out("data"); out << "ZZ"; }
    char b[3] = {0}; int fd = open("data", O_RDONLY); read(fd, b, 2);
    fprintf(stderr, "after ofstream, proxy read [%s] (Linux: [ZZ])\n", b);
  } else if (m == 'k') {
    char t[] = "tmpXXXXXX"; int fd = mkstemp(t);
    long w = write(fd, "Q", 1);
    fprintf(stderr, "mkstemp fd=%d write=%ld\n", fd, w);
    unlink(t);
  }
  return 0;
}
