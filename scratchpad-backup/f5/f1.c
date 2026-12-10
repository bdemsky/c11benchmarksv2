// eventfd written with writev: the reader must get the value (no deadlock)
#include <pthread.h>
#include <sys/eventfd.h>
#include <sys/uio.h>
#include <unistd.h>
#include <stdint.h>
#include <stdio.h>
#include <assert.h>
int efd;
void *w(void *a) {
	uint64_t one = 1;
	struct iovec iov = { &one, 8 };
	assert(writev(efd, &iov, 1) == 8);
	return 0;
}
int main() {
	pthread_t t;
	efd = eventfd(0, 0);
	pthread_create(&t, 0, w, 0);
	uint64_t v = 0;
	assert(read(efd, &v, 8) == 8);
	assert(v == 1);
	pthread_join(t, 0);
	printf("OUT ok\n");
	return 0;
}
