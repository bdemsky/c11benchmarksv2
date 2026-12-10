// pipe that left the model (dprintf); then poll(-1) on it with nothing to come: a deadlock
#include <pthread.h>
#include <poll.h>
#include <unistd.h>
#include <stdio.h>
int p[2];
int main() {
	pipe(p);
	dprintf(p[1], "y");
	char d; read(p[0], &d, 1);
	struct pollfd pf = { p[0], POLLIN, 0 };
	poll(&pf, 1, -1);
	return 0;
}
