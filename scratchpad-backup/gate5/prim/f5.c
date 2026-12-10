// parent polls (R=0) or reads (R=1) a pipe whose writer is a forked child that takes 4 s
#include <poll.h>
#include <unistd.h>
#include <stdio.h>
#include <sys/wait.h>
#include <sys/resource.h>
int p[2];
int main() {
	pipe(p);
	if (fork() == 0) { sleep(4); write(p[1], "x", 1); _exit(0); }
	char c;
#if R == 0
	struct pollfd pf = { p[0], POLLIN, 0 };
	poll(&pf, 1, -1);
#endif
	read(p[0], &c, 1);
	wait(NULL);
	struct rusage ru; getrusage(RUSAGE_SELF, &ru);
	printf("OUT got %c maxrss=%ld MB\n", c, ru.ru_maxrss / 1024);
	return 0;
}
