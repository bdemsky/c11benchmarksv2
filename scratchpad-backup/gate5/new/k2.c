// pipe escaped (non-external) by dprintf; consumer drains it, then waits (P: poll / read) for B's next action (A: 0 write, 1 dprintf, 2 close -> EOF, 3 writev, 4 splice? no: eventfd)
#include <pthread.h>
#include <poll.h>
#include <unistd.h>
#include <stdio.h>
#include <sys/uio.h>
#include <assert.h>
#ifndef A
#define A 0
#endif
int p[2];
void *wr(void *a) {
	usleep(3000);
#if A == 0
	write(p[1], "y", 1);
#elif A == 1
	dprintf(p[1], "y");
#elif A == 2
	close(p[1]);
#else
	struct iovec v = { (void*)"y", 1 }; writev(p[1], &v, 1);
#endif
	return 0;
}
int main() {
	pipe(p);
	dprintf(p[1], "x");
	char ch; read(p[0], &ch, 1);
	pthread_t t; pthread_create(&t, 0, wr, 0);
#ifdef P
	struct pollfd pf = { p[0], POLLIN, 0 };
	poll(&pf, 1, -1);
#endif
	int r = read(p[0], &ch, 1);
	pthread_join(t, 0);
	printf("OUT ok %d %c\n", r, ch);
	assert(A == 2 ? r == 0 : (r == 1 && ch == 'y'));
	return 0;
}
