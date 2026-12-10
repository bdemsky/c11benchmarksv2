// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x30 => Number of buggy executions: 0
// An epoll loop woken by an eventfd.  epoll_wait's answer came from the
// kernel, so a -g replay could see another answer than the recorded run
// (a replay mismatch).  A list of modelled read ends is now a poll of them.
#include <unistd.h>
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <pthread.h>
#include <stdint.h>
#include <assert.h>
int e; int data;
void *W(void *a) { data = 1; uint64_t one = 1; write(e, &one, 8); return 0; }
int main() { pthread_t t; e = eventfd(0, EFD_NONBLOCK); int ep = epoll_create1(0);
	struct epoll_event ee = { EPOLLIN, { .fd = e } }, eo[2];
	epoll_ctl(ep, EPOLL_CTL_ADD, e, &ee);
	pthread_create(&t, 0, W, 0);
	int k = epoll_wait(ep, eo, 2, -1); assert(k == 1);
	uint64_t v; int n = read(e, &v, 8); assert(n == 8); assert(data == 1);
	pthread_join(t, 0); return 0; }
