// epoll: a pipe read end registered, dup'ed, original closed (the kernel keeps the registration
// while the dup is open); plus an eventfd that is never written. The pipe gets a byte: epoll_wait must return.
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <pthread.h>
#include <unistd.h>
#include <stdio.h>
#include <assert.h>
int p[2], ep, ev2, d;
void *w(void *a) { write(p[1], "x", 1); return 0; }
int main() {
	pthread_t t;
	pipe(p); ev2 = eventfd(0, 0); ep = epoll_create1(0);
	struct epoll_event e = { EPOLLIN, { .u32 = 1 } }, e2 = { EPOLLIN, { .u32 = 2 } }, out;
	epoll_ctl(ep, EPOLL_CTL_ADD, p[0], &e);
	epoll_ctl(ep, EPOLL_CTL_ADD, ev2, &e2);
	d = dup(p[0]);
	close(p[0]);
	pthread_create(&t, 0, w, 0);
	int n = epoll_wait(ep, &out, 1, -1);
	assert(n == 1 && out.data.u32 == 1);
	char c; assert(read(d, &c, 1) == 1);
	pthread_join(t, 0);
	printf("OUT ok\n");
	return 0;
}
