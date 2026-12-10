// two consumers poll+read one pipe; NW bytes written. With NW=1 one consumer waits forever: a deadlock.
#include <pthread.h>
#include <poll.h>
#include <sys/select.h>
#include <unistd.h>
#include <fcntl.h>
#include <stdio.h>
#include <errno.h>
#include <assert.h>
#ifndef NW
#define NW 1
#endif
int p[2];
void *cons(void *a) {
	char c;
	while (1) {
#ifdef SEL
		fd_set r; FD_ZERO(&r); FD_SET(p[0], &r);
		select(p[0] + 1, &r, 0, 0, 0);
#else
		struct pollfd pf = { p[0], POLLIN, 0 };
		poll(&pf, 1, -1);
#endif
		if (read(p[0], &c, 1) == 1) break;
	}
	return 0;
}
int main() {
	pthread_t t1, t2;
	pipe2(p, O_NONBLOCK);
	pthread_create(&t1, 0, cons, 0);
	pthread_create(&t2, 0, cons, 0);
	for (int i = 0; i < NW; i++) write(p[1], "a", 1);
	pthread_join(t1, 0);
	pthread_join(t2, 0);
	printf("OUT ok\n");
	return 0;
}
