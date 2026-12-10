// escaped pipe (dprintf), drained, then epoll_wait(-1) with no writer: hangs natively
#include <sys/epoll.h>
#include <unistd.h>
#include <stdio.h>
int p[2];
int main() {
	pipe(p); dprintf(p[1], "x"); char ch; read(p[0], &ch, 1);
	int ep = epoll_create1(0); struct epoll_event e = { EPOLLIN, { .fd = p[0] } };
	epoll_ctl(ep, EPOLL_CTL_ADD, p[0], &e);
	struct epoll_event out; int r = epoll_wait(ep, &out, 1, -1);
	printf("OUT %d\n", r);
	return 0;
}
