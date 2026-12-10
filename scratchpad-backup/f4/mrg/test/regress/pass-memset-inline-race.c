/* The range of an llvm.memset.inline (here 200 bytes, reported in a loop
 * of 8-byte chunks) is still checked for races: the other thread's plain
 * write of buf[150] races with it. */
// EXPECT: -x20 => Data race detected
#include <pthread.h>
char buf[200];
static void *t(void *arg) { buf[150] = 1; return 0; }
int main(void) {
	pthread_t p;
	pthread_create(&p, 0, t, 0);
	__builtin_memset_inline(buf, 0, sizeof buf);
	pthread_join(p, 0);
	return buf[150] == 7;
}
