#define _GNU_SOURCE
#include <signal.h>
#include <sys/time.h>
#include <execinfo.h>
#include <unistd.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <dlfcn.h>
#include <stdlib.h>
#include <pthread.h>
static int fd = -1;
static void h(int s, siginfo_t *si, void *uc) {
	void *b[12]; int n = backtrace(b, 12);
	char buf[2048]; int len = 0;
	for (int i = 2; i < n && len < 1900; i++) {
		Dl_info d; if (dladdr(b[i], &d) && d.dli_fname && strstr(d.dli_fname, "libmodel"))
			len += snprintf(buf + len, 2048 - len, "%lx ", (unsigned long)((char*)b[i] - (char*)d.dli_fbase));
	}
	buf[len++] = '\n'; if (fd >= 0) write(fd, buf, len);
}
static void arm(void) {
	char p[256]; snprintf(p, 256, "%s/prof.%d", getenv("PROFDIR"), getpid());
	fd = open(p, O_WRONLY|O_CREAT|O_APPEND, 0644);
	struct sigaction sa; memset(&sa, 0, sizeof sa); sa.sa_sigaction = h; sa.sa_flags = SA_SIGINFO|SA_RESTART;
	sigaction(SIGPROF, &sa, 0);
	struct itimerval it = {{0, 20000}, {0, 20000}}; setitimer(ITIMER_PROF, &it, 0);
}
__attribute__((constructor)) static void init(void) { arm(); pthread_atfork(0, 0, arm); }
