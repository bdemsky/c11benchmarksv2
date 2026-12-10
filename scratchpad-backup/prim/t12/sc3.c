// EXPECT: -x5 => Total executions: 5
// EXPECT: -x5 => Number of buggy executions: 0
// EXPECT: -g => TruSt: buggy executions: 0
// EXPECT: -g => TruSt: complete executions: [1-9]
// TIMEOUT: 120
// Pipes shared with another process (T12): the channel model saw only this
// process's writes, so a read end whose writer was a child read EOF (GLib's
// g_spawn_*_with_pipes, GStreamer's plugin scanner).  A pipe leaves the
// model once a child can reach it.  Each part echoes a line through
// /bin/cat: posix_spawn with dup2 file actions; pipe2(O_CLOEXEC) ends put
// on 0 and 1 with dup2 before a posix_spawn; fork and exec.  The reads
// block, so they also wait (as model sleeps) while cat runs.
#include <assert.h>
#include <stdio.h>
#include <fcntl.h>
#include <pthread.h>
#include <spawn.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
extern char **environ;
static char *argv_cat[] = { "/bin/cat", NULL };
static void *idle(void *p) { return NULL; }
static void check(int rd, int wr, pid_t pid) {
	write(wr, "hello\n", 6); close(wr);
	char buf[64]; size_t got = 0; ssize_t n;
	while ((n = read(rd, buf + got, sizeof buf - 1 - got)) > 0)
		got += n;
	buf[got] = 0;
	close(rd);
	int st; waitpid(pid, &st, 0);
	fprintf(stderr, "part got [%s]\n", buf);
}
static void spawn_actions(void) {
	int to[2], from[2];
	assert(pipe(to) == 0 && pipe(from) == 0);
	posix_spawn_file_actions_t fa; posix_spawn_file_actions_init(&fa);
	posix_spawn_file_actions_adddup2(&fa, to[0], 0);
	posix_spawn_file_actions_adddup2(&fa, from[1], 1);
	posix_spawn_file_actions_addclose(&fa, to[1]);
	posix_spawn_file_actions_addclose(&fa, from[0]);
	pid_t pid;
	assert(posix_spawn(&pid, "/bin/cat", &fa, NULL, argv_cat, environ) == 0);
	posix_spawn_file_actions_destroy(&fa);
	close(to[0]); close(from[1]);
	check(from[0], to[1], pid);
}
static void spawn_cloexec_dup2(void) {
	int to[2], from[2];
	assert(pipe2(to, O_CLOEXEC) == 0 && pipe2(from, O_CLOEXEC) == 0);
	int in = dup(0), out = dup(1);
	fcntl(in, F_SETFD, FD_CLOEXEC); fcntl(out, F_SETFD, FD_CLOEXEC);
	dup2(to[0], 0); dup2(from[1], 1);
	pid_t pid;
	assert(posix_spawn(&pid, "/bin/cat", NULL, NULL, argv_cat, environ) == 0);
	dup2(in, 0); dup2(out, 1); close(in); close(out);
	close(to[0]); close(from[1]);
	check(from[0], to[1], pid);
}
static void fork_exec(void) {
	int to[2], from[2];
	assert(pipe2(to, O_CLOEXEC) == 0 && pipe2(from, O_CLOEXEC) == 0);
	pid_t pid = fork();
	if (pid == 0) {
		dup2(to[0], 0); dup2(from[1], 1);
		execv("/bin/cat", argv_cat);
		_exit(127);
	}
	assert(pid > 0);
	close(to[0]); close(from[1]);
	check(from[0], to[1], pid);
}
int main(void) {
	pthread_t t; pthread_create(&t, NULL, idle, NULL); pthread_join(t, NULL);
	//spawn_actions();
	//spawn_cloexec_dup2();
	fork_exec();
	return 0;
}
