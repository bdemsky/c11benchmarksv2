// Thread B blocks in poll() on a pipe until thread A writes to it.
// Natively prints "got x". Under C11Tester, if B runs first its real poll()
// blocks the only running thread, so A never gets to write: the run hangs.
#include <poll.h>
#include <pthread.h>
#include <stdio.h>
#include <unistd.h>
static int fds[2];
static void *reader(void *p) {
	struct pollfd pfd = { fds[0], POLLIN, 0 };
	poll(&pfd, 1, -1);
	char c; read(fds[0], &c, 1);
	printf("got %c\n", c);
	return NULL;
}
int main(void) {
	pipe(fds);
	pthread_t t; pthread_create(&t, NULL, reader, NULL);
	usleep(1000);  /* let the reader reach poll() first */
	write(fds[1], "x", 1);
	pthread_join(t, NULL);
	return 0;
}
