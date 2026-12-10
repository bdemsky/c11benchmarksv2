#include <stdlib.h>
#include <signal.h>
#include <unistd.h>
#include <sys/syscall.h>
int main(int c, char **v) { for (int i = 2; i < c; i++) syscall(SYS_tgkill, atoi(v[1]), atoi(v[i]), SIGWINCH); return 0; }
