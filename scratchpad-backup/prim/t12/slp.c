#include <pthread.h>
#include <stdatomic.h>
#include <time.h>
#include <sys/wait.h>
#include <unistd.h>
atomic_ulong w;
static void *idle(void *p) { atomic_fetch_add(&w, 0); return NULL; }
int main(void) {
	pthread_t t; pthread_create(&t, NULL, idle, NULL); pthread_join(t, NULL);
	pid_t pid = fork();
	if (pid == 0) { usleep(20000); _exit(0); }
	for (int i = 0; i < 2000; i++) {
		int st; if (waitpid(pid, &st, WNOHANG) == pid) break;
		struct timespec s = {0, 1000000}; nanosleep(&s, 0);
	}
	atomic_fetch_add(&w, 0);
	return 0;
}
