// EXPECT: -x20 => Number of buggy executions: 0
/* Model threads share one kernel thread; gettid must still differ per
 * thread (libc++abi's static-init guard records the owner's tid and
 * aborted with "recursive initialization" when another thread asked
 * while the guard was held: ClickHouse T2).  Main keeps the process id. */
#define _GNU_SOURCE
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <sys/syscall.h>
#include <unistd.h>
static long tids[2];
static void *f(void *a) {
	long i = (long)a;
	tids[i] = syscall(SYS_gettid);
	assert(gettid() == tids[i]);
	return 0;
}
int main() {
	pthread_t t[2];
	for (long i = 0; i < 2; i++) pthread_create(&t[i], 0, f, (void *)i);
	for (int i = 0; i < 2; i++) pthread_join(t[i], 0);
	assert(tids[0] != tids[1]);
	assert(tids[0] != getpid() && tids[1] != getpid());
	assert(syscall(SYS_gettid) == getpid());
	return 0;
}
