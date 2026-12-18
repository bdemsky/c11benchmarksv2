// Calls outside the proxy's supported subset on proxied files/names.
// Each mode should either behave like Linux or stop with a proxy message.
#include <fcntl.h>
#include <unistd.h>
#include <stdio.h>
#include <string.h>
#include <dirent.h>
#include <sys/uio.h>
#include <sys/stat.h>
#include <sys/sendfile.h>
int main(int argc, char **argv) {
  char mode = argv[1][0];
  char buf[8] = {0};
  if (mode == 'v') {           // pwritev then pread
    int fd = open("data", O_RDWR);
    struct iovec v = {(void *)"XY", 2};
    long w = pwritev(fd, &v, 1, 0);
    long r = pread(fd, buf, 2, 0);
    fprintf(stderr, "pwritev=%ld pread=%ld [%.2s] (Linux: 2 2 [XY])\n", w, r, buf);
  } else if (mode == 'p') {    // preadv
    int fd = open("data", O_RDONLY);
    struct iovec v = {buf, 2};
    long r = preadv(fd, &v, 1, 0);
    fprintf(stderr, "preadv=%ld [%.2s] (Linux: 2 [AB])\n", r, buf);
  } else if (mode == 's') {    // fstatat on a proxy-created file
    int fd = open("newfile", O_CREAT | O_WRONLY, 0644);
    write(fd, "hello", 5);
    struct stat st;
    int r = fstatat(AT_FDCWD, "newfile", &st, 0);
    fprintf(stderr, "fstatat=%d size=%ld (Linux: 0 5)\n", r, r ? -1L : (long)st.st_size);
  } else if (mode == 'a') {    // faccessat on a proxy-unlinked file
    unlink("data");
    int r = faccessat(AT_FDCWD, "data", F_OK, 0);
    fprintf(stderr, "faccessat after unlink=%d (Linux: -1)\n", r);
  } else if (mode == 'd') {    // readdir after create + unlink
    int fd = open("newfile", O_CREAT | O_WRONLY, 0644);
    close(fd);
    unlink("data");
    DIR *d = opendir(".");
    int seen_new = 0, seen_data = 0;
    for (struct dirent *e; d && (e = readdir(d));) {
      seen_new |= !strcmp(e->d_name, "newfile");
      seen_data |= !strcmp(e->d_name, "data");
    }
    fprintf(stderr, "readdir newfile=%d data=%d (Linux: 1 0)\n", seen_new, seen_data);
  } else if (mode == 'c') {    // copy_file_range between proxied files
    int in = open("data", O_RDONLY);
    int out = open("copy", O_CREAT | O_RDWR, 0644);
    long n = copy_file_range(in, NULL, out, NULL, 2, 0);
    long r = pread(out, buf, 2, 0);
    fprintf(stderr, "copy_file_range=%ld pread=%ld [%.2s] (Linux: 2 2 [AB])\n", n, r, buf);
  } else if (mode == 'f') {    // sendfile
    int in = open("data", O_RDONLY);
    int out = open("copy", O_CREAT | O_RDWR, 0644);
    long n = sendfile(out, in, NULL, 2);
    long r = pread(out, buf, 2, 0);
    fprintf(stderr, "sendfile=%ld pread=%ld [%.2s] (Linux: 2 2 [AB])\n", n, r, buf);
  } else if (mode == 'l') {    // fallocate/posix_fallocate size change
    int fd = open("data", O_RDWR);
    int r = posix_fallocate(fd, 0, 100);
    off_t end = lseek(fd, 0, SEEK_END);
    fprintf(stderr, "posix_fallocate=%d size=%ld (Linux: 0 100)\n", r, (long)end);
  }
  return 0;
}
