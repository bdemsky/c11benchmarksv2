#include "common.h"
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>
static char big[4 << 20] __attribute__((aligned(4096)));
static void logit(const char *m, int k) { int lf = open(LOGF, O_WRONLY|O_APPEND|O_CREAT, 0644); write(lf, m, k); close(lf); }
static void *t(void *a) {
	int v = atomic_load_explicit(&x, memory_order_relaxed);
	atomic_store_explicit(&x, 1, memory_order_relaxed);
	if (a) return 0;
	int bad = 0; for (int i = 0; i < (4 << 20); i += 4096) bad += big[i] != 7;
	char m[100]; int k = snprintf(m, 100, "REPRO v=%d bad=%d\n", v, bad); logit(m, k);
	if (bad) (void)atomic_load_explicit(&x, memory_order_relaxed);
	big[4096 * 5] = 9;	/* a write: soft-dirty case */
	return 0;
}
int main(void) {
	memset(big, 7, sizeof big);
	int r = madvise(big, sizeof big, MADV_PAGEOUT);
	usleep(300000); unsigned char vec[1024]; mincore(big, sizeof big, vec); int res = 0; for (int i = 0; i < 1024; i++) res += vec[i] & 1; char m[100]; int k = snprintf(m, 100, "pageout=%d resident=%d\n", r, res); logit(m, k);
	pthread_t a, b;
	pthread_create(&a, 0, t, 0); pthread_create(&b, 0, t, (void*)1);
	pthread_join(a, 0); pthread_join(b, 0);
	return 0;
}
