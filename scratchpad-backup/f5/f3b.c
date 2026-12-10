// one consumer poll(-1)+read on an empty pipe nobody writes: a deadlock (V: 0 poll+read, 1 poll only, 2 two pollers)
#include <pthread.h>
#include <poll.h>
#include <unistd.h>
#include <fcntl.h>
int p[2];
void *cons(void *a) {
	struct pollfd pf = { p[0], POLLIN, 0 };
	poll(&pf, 1, -1);
	return 0;
}
int main() {
	pthread_t t1, t2;
	pipe2(p, O_NONBLOCK);
	pthread_create(&t1, 0, cons, 0);
#if V >= 2
	pthread_create(&t2, 0, cons, 0);
	pthread_join(t2, 0);
#endif
	pthread_join(t1, 0);
	return 0;
}
