// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -x10 => Number of buggy executions: 0
// fdopen + fclose closed the pipe without close(): the stale mapping made
// a later pipe() reusing the numbers look closed or full.  And a short
// read of an empty non-blocking eventfd must fail with EINVAL, as the
// kernel's, not EAGAIN.
#include <unistd.h>
#include <stdio.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <sys/eventfd.h>
#include <assert.h>
int main() {
	int p[2]; pipe(p);
	FILE *f = fdopen(p[1], "w"); fputs("hi", f); fclose(f);
	char b[8]; assert(read(p[0], b, 8) == 2); assert(read(p[0], b, 8) == 0);
	close(p[0]);
	int q[2]; pipe(q);
	assert(write(q[1], "x", 1) == 1); assert(read(q[0], b, 1) == 1);
	int e = eventfd(0, EFD_NONBLOCK);
	errno = 0; assert(read(e, b, 4) == -1 && errno == EINVAL);
	errno = 0; assert(read(e, b, 8) == -1 && errno == EAGAIN);
	return 0; }
