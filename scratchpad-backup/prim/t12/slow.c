#include <assert.h>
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
	int from[2]; pipe(from);
	posix_spawn_file_actions_t fa; posix_spawn_file_actions_init(&fa);
	posix_spawn_file_actions_adddup2(&fa, from[1], 1);
	char *argv[] = { "/bin/sh", "-c", "sleep 0.2; echo hi", NULL };
	pid_t pid;
	assert(posix_spawn(&pid, "/bin/sh", &fa, NULL, argv, environ) == 0);
	close(from[1]);
	char buf[16]; ssize_t n = read(from[0], buf, 15);
	fprintf(stderr, "n=%zd\n", n);
	waitpid(pid, 0, 0);
	return 0;
}
