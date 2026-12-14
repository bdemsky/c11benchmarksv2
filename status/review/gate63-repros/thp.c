#include "common.h"
#include <fcntl.h>
#include <unistd.h>
#include <sys/mman.h>
static char *big;
#define SZ (8 << 20)
static void logit(const char *m, int k) { int lf = open(LOGF, O_WRONLY|O_APPEND|O_CREAT, 0644); write(lf, m, k); close(lf); }
static void *t(void *a) {
	int v = atomic_load_explicit(&x, memory_order_relaxed);
	atomic_store_explicit(&x, 1, memory_order_relaxed);
	if (a) return 0;
	int bad = 0; for (int i = 0; i < SZ; i += 4096) bad += big[i] != (i < SZ/2 ? 7 : 0);
	char m[100]; int k = snprintf(m, 100, "REPRO v=%d bad=%d\n", v, bad); logit(m, k);
	if (bad) (void)atomic_load_explicit(&x, memory_order_relaxed);
	for (int i = 0; i < SZ; i += 4096 * 3) big[i] = 9;	/* written: present and absent halves */
	return 0;
}
int main(void) {
	char *p = mmap(0, SZ + (2 << 20), PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
	big = (char *)(((uintptr_t)p + (2 << 20) - 1) & ~((uintptr_t)(2 << 20) - 1));
	madvise(big, SZ, MADV_HUGEPAGE);
	memset(big, 7, SZ / 2);
	FILE *f = fopen("/proc/self/smaps_rollup", "r"); char l[200]; long ah = 0; while (fgets(l, 200, f)) sscanf(l, "AnonHugePages: %ld", &ah); fclose(f);
	char m[100]; int k = snprintf(m, 100, "anonhuge=%ld kB\n", ah); logit(m, k);
	pthread_t a, b;
	pthread_create(&a, 0, t, 0); pthread_create(&b, 0, t, (void*)1);
	pthread_join(a, 0); pthread_join(b, 0);
	return 0;
}
