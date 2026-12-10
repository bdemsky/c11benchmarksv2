// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// EXPECT: -x30 => Number of buggy executions: 0
// writev and dprintf write a pipe without write(): the model saw the pipe
// empty, and the reader was reported as deadlocked.  writev is modelled;
// dprintf takes the pipe out of the model.
#define USE_DPRINTF
#include <unistd.h>
#include <sys/uio.h>
#include <pthread.h>
#include <stdio.h>
#include <assert.h>
int p[2];
void *W(void *a) {
#ifdef USE_DPRINTF
	dprintf(p[1], "hi");
#else
	struct iovec v = { "hi", 2 }; writev(p[1], &v, 1);
#endif
	return 0; }
int main() { pthread_t t; pipe(p); pthread_create(&t, 0, W, 0);
	char b[8]; int n = read(p[0], b, 8); assert(n == 2);
	pthread_join(t, 0); return 0; }
