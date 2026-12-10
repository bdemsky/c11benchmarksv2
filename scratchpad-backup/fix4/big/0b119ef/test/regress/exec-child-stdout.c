/* Review round 3, finding 14: the exec wrappers restored the model's
 * stdout over a forked child's dup2 of a pipe onto fd 1, so the parent
 * read nothing from the pipe (fixed by e4ffd63: stdout is restored only
 * if fd 1 is still the capture file).  execv, then execl. */
// EXPECT: -x 3 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
// TIMEOUT: 60
#include <assert.h>
#include <pthread.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
static void *thr(void *a) { return 0; }
static void echo_through_pipe(int use_execl) {
	int p[2];
	pipe(p);
	pid_t c = fork();
	if (c == 0) {
		dup2(p[1], 1); close(p[0]); close(p[1]);
		if (use_execl) {
			execl("/bin/echo", "echo", "hello-from-child", (char *)0);
		} else {
			char *av[] = {"echo", "hello-from-child", 0};
			execv("/bin/echo", av);
		}
		_exit(127);
	}
	close(p[1]);
	char buf[100];
	ssize_t n = read(p[0], buf, 99);
	if (n < 0)
		n = 0;
	buf[n] = 0;
	close(p[0]);
	waitpid(c, 0, 0);
	assert(strcmp(buf, "hello-from-child\n") == 0);
}
int main() {
	pthread_t t;
	pthread_create(&t, 0, thr, 0);
	pthread_join(t, 0);
	echo_through_pipe(0);
	echo_through_pipe(1);
	return 0;
}
