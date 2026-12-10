// EXPECT: -x10 => Number of complete, bug-free executions: 10
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -g => TruSt: buggy executions: 0
// poll, ppoll, select, pselect and epoll_wait on a pipe that another
// thread writes.  They were not intercepted (only epoll_wait was): a
// thread that blocked in the kernel blocked every model thread, so the
// run hung in its first execution (QGroundControl: GLib's and Qt's event
// loops wait in ppoll).  A zero timeout must not wait, and a finite one
// on a descriptor that nobody makes ready expires.
#define _GNU_SOURCE
#include <pthread.h>
#include <poll.h>
#include <sys/select.h>
#include <sys/epoll.h>
#include <assert.h>
#include <unistd.h>
#include <time.h>
int p[2];
void *writer(void *a){ usleep(1000); write(p[1], "x", 1); return 0; }
static void drain(void){ char c; assert(read(p[0], &c, 1) == 1); }
static pthread_t start(void){ pthread_t t; pthread_create(&t, 0, writer, 0); return t; }
int main(){
	pipe(p);
	struct pollfd pf = { p[0], POLLIN, 0 };
	assert(poll(&pf, 1, 0) == 0);
	assert(poll(&pf, 1, 5) == 0);	/* nobody writes: times out */
	pthread_t t = start();
	assert(poll(&pf, 1, -1) == 1 && (pf.revents & POLLIN));
	drain(); pthread_join(t, 0);

	t = start();
	assert(ppoll(&pf, 1, NULL, NULL) == 1);
	drain(); pthread_join(t, 0);

	fd_set rs; FD_ZERO(&rs); FD_SET(p[0], &rs);
	struct timeval zero = { 0, 0 };
	assert(select(p[0] + 1, &rs, 0, 0, &zero) == 0);
	t = start();
	FD_ZERO(&rs); FD_SET(p[0], &rs);
	assert(select(p[0] + 1, &rs, 0, 0, NULL) == 1 && FD_ISSET(p[0], &rs));
	drain(); pthread_join(t, 0);

	t = start();
	FD_ZERO(&rs); FD_SET(p[0], &rs);
	assert(pselect(p[0] + 1, &rs, 0, 0, NULL, NULL) == 1);
	drain(); pthread_join(t, 0);

	int ep = epoll_create1(0);
	struct epoll_event ev = { EPOLLIN, { 0 } }, out;
	epoll_ctl(ep, EPOLL_CTL_ADD, p[0], &ev);
	t = start();
	assert(epoll_wait(ep, &out, 1, -1) == 1);
	drain(); pthread_join(t, 0);
	return 0; }
