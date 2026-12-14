#include "common.h"
#include <errno.h>
#include <sys/stat.h>
#include <dirent.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/utsname.h>
static char big[1 << 20];
static char *hb;
static void logit(const char *m, int k) { int lf = open(LOGF, O_WRONLY|O_APPEND|O_CREAT, 0644); write(lf, m, k); close(lf); }
static void *t(void *a) {
	int v = atomic_load_explicit(&x, memory_order_relaxed);
	atomic_store_explicit(&x, 1, memory_order_relaxed);
	if (a) return 0;
	errno = 0;
	int r1 = stat("/etc/passwd", (struct stat *)(big + 4096 * 10)); int e1 = errno;
	int r2 = uname((struct utsname *)(big + 4096 * 20));
	int r3 = stat("/etc/passwd", (struct stat *)(hb + 4096 * 100));
	FILE *f = fopen("/etc/passwd", "r"); char *fb = malloc(65536); setvbuf(f, fb + 30000, _IOFBF, 4096);
	char line[256]; int got = fgets(line, sizeof line, f) != NULL; fclose(f);
	DIR *d = opendir("/etc"); int n = 0; if (d) { while (readdir(d)) n++; closedir(d); }
	char m[200]; int k = snprintf(m, 200, "REPRO v=%d stat=%d(%d) uname=%d heapstat=%d fgets=%d readdir=%d\n", v, r1, e1, r2, r3, got, n);
	logit(m, k);
	if (r1) (void)atomic_load_explicit(&x, memory_order_relaxed);
	return 0;
}
int main(void) {
	hb = malloc(1 << 20);
	pthread_t a, b;
	pthread_create(&a, 0, t, 0); pthread_create(&b, 0, t, (void*)1);
	pthread_join(a, 0); pthread_join(b, 0);
	return 0;
}
