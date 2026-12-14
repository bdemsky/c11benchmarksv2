#include "common.h"
#include <fcntl.h>
#include <unistd.h>
static char big[1 << 20];
static void logit(const char *m, int k) { int lf = open(LOGF, O_WRONLY|O_APPEND|O_CREAT, 0644); write(lf, m, k); close(lf); }
static void *t(void *a) {
	int v = atomic_load_explicit(&x, memory_order_relaxed);
	atomic_store_explicit(&x, 1, memory_order_relaxed);
	if (a) return 0;
	FILE *f = fopen("/etc/passwd", "r"); setvbuf(f, big + 4096 * 50 + 4096 * v * 3, _IOFBF, 4096);
	char line[256]; int got = fgets(line, sizeof line, f) != NULL; fclose(f);
	char m[200]; int k = snprintf(m, 200, "REPRO v=%d fgets=%d\n", v, got); logit(m, k);
	if (!got) (void)atomic_load_explicit(&x, memory_order_relaxed);
	return 0;
}
int main(void) {
	pthread_t a, b;
	pthread_create(&a, 0, t, 0); pthread_create(&b, 0, t, (void*)1);
	pthread_join(a, 0); pthread_join(b, 0);
	return 0;
}
