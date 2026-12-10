#define _GNU_SOURCE
#include <execinfo.h>
#include <signal.h>
#include <stdio.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>
#include <stdlib.h>
#include <sys/syscall.h>
static void h(int s) {
	char path[256]; snprintf(path, sizeof path, "%s/bt.%d.%ld", (getenv("BTDIR") ? getenv("BTDIR") : "/home/bdemsky/mc/benchmarks/scripts/qgc/logs/glib/bt"), getpid(), (long)syscall(SYS_gettid));
	int fd = open(path, O_WRONLY|O_CREAT|O_APPEND, 0644);
	void *b[128]; int n = backtrace(b, 128);
	dprintf(fd, "---\n"); backtrace_symbols_fd(b, n, fd);
	int m = open("/proc/self/maps", O_RDONLY); char buf[65536]; ssize_t r;
	char mp[256]; snprintf(mp, sizeof mp, "%s/maps.%d", (getenv("BTDIR") ? getenv("BTDIR") : "/home/bdemsky/mc/benchmarks/scripts/qgc/logs/glib/bt"), getpid());
	int mf = open(mp, O_WRONLY|O_CREAT|O_TRUNC, 0644);
	while ((r = read(m, buf, sizeof buf)) > 0) write(mf, buf, r);
	close(m); close(mf); close(fd);
}
__attribute__((constructor)) static void init(void) { struct sigaction sa; memset(&sa,0,sizeof sa); sa.sa_handler=h; sa.sa_flags=SA_RESTART; sigaction(SIGWINCH,&sa,0); void *b[4]; backtrace(b,4); }
