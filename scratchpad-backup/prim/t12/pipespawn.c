// Suspected tool problem (lib-next 21f8ee0): pipes shared with another process.
// libmodel now models pipes as channels, but a pipe whose other end belongs to a
// spawned process (GStreamer's external plugin scanner, any g_spawn_*_with_pipes)
// must go through the kernel.  The model program spawns /bin/cat with stdin and stdout
// on two pipes, writes a line, closes, and reads the echo back.  Natively it prints
// "got: hello".  A second thread exists so that the model is running.
#include <pthread.h>
#include <spawn.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
extern char **environ;
static void *idle(void *p) { return NULL; }
int main(void) {
	pthread_t t; pthread_create(&t, NULL, idle, NULL); pthread_join(t, NULL);
	int to[2], from[2];
	if (pipe(to) || pipe(from)) { perror("pipe"); return 1; }
	posix_spawn_file_actions_t fa; posix_spawn_file_actions_init(&fa);
	posix_spawn_file_actions_adddup2(&fa, to[0], 0);
	posix_spawn_file_actions_adddup2(&fa, from[1], 1);
	posix_spawn_file_actions_addclose(&fa, to[1]);
	posix_spawn_file_actions_addclose(&fa, from[0]);
	char *argv[] = { "/bin/cat", NULL };
	pid_t pid;
	if (posix_spawn(&pid, "/bin/cat", &fa, NULL, argv, environ)) { perror("spawn"); return 1; }
	close(to[0]); close(from[1]);
	write(to[1], "hello\n", 6); close(to[1]);
	char buf[64]; ssize_t n = read(from[0], buf, sizeof buf - 1);
	buf[n > 0 ? n : 0] = 0;
	printf("got: %s(n=%zd)\n", buf, n);
	int st; waitpid(pid, &st, 0);
	return 0;
}
