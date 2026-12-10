/* pthread_once is not modelled: the initializer's plain writes are not
 * ordered before another caller's reads, so C11Tester reports a race that
 * cannot happen (glibc's pthread_once has acquire/release semantics).
 * Mirrors butil::IsIOBufProfilerEnabled (iobuf_profiler.cpp:72). */
#include <pthread.h>
#include <stdio.h>
static pthread_once_t once = PTHREAD_ONCE_INIT;
static int enabled;               /* written only inside the once-initializer */
static void init(void) { enabled = 1; }
static void *reader(void *a) {
	pthread_once(&once, init);
	return (void *)(long)enabled; /* reported as racing with init's write */
}
int main(void) {
	pthread_t t[2];
	for (int i = 0; i < 2; i++) pthread_create(&t[i], 0, reader, 0);
	for (int i = 0; i < 2; i++) pthread_join(t[i], 0);
	printf("enabled=%d\n", enabled);
	return 0;
}
