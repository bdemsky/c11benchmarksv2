// EXPECT: -v1 -x2 => Total executions: 2
// EXPECT: -v1 -x2 => stdout: v=[01]
// T1 reproducer: what Google Benchmark's MaybeReenterWithoutASLR does before
// the first thread: personality(ADDR_NO_RANDOMIZE); fork a child that execs
// the binary with a test argument that writes 1 byte to a pipe and exits; waitpid; then execv(argv[0]).
// Under C11Tester (ASLR on), the re-executed image's stdout and the model's
// summary are lost and the exit status is 0.  With `setarch -R` (no re-exec)
// everything is printed.
#include <atomic>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <sys/personality.h>
#include <sys/wait.h>
#include <thread>
#include <unistd.h>
std::atomic<int> x{0};
int main(int argc, char **argv) {
  if (argc == 2 && !strncmp(argv[1], "--child=", 8)) {
    int fd = atoi(argv[1] + 8);
    char r = 1;
    if (write(fd, &r, 1) != 1) exit(1);
    close(fd);
    exit(0);
  }
  int p = personality(0xffffffff);
  if (!(p & ADDR_NO_RANDOMIZE)) {
    personality(p | ADDR_NO_RANDOMIZE);
    int pfd[2];
    if (pipe(pfd) != 0) return 1;
    pid_t pid = fork();
    if (pid == 0) {
      close(pfd[0]);
      char arg[64];
      snprintf(arg, sizeof arg, "--child=%d", pfd[1]);
      char *a[] = {argv[0], arg, nullptr};
      execv(argv[0], a);
      _exit(1);
    }
    close(pfd[1]);
    char r = 0;
    ssize_t n = read(pfd[0], &r, 1);
    close(pfd[0]);
    int st;
    waitpid(pid, &st, 0);
    if (!(st == 0 && n == 1 && r == 1)) { fprintf(stderr, "child check failed\n"); }
    execv(argv[0], argv);
  }
  fprintf(stderr, "stderr: running without ASLR\n");
  std::thread t([] { x.store(1, std::memory_order_release); });
  int v = x.load(std::memory_order_acquire);
  t.join();
  printf("stdout: v=%d\n", v);
  return 0;
}
