#include <execinfo.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <dlfcn.h>
#include <stdarg.h>

#include <model-assert.h>

#include "common.h"
#include "model.h"
#include "stacktrace.h"
#include "output.h"

#define MAX_TRACE_LEN 100

/** @brief Model-checker output file descriptor; default to stdout until redirected */
int model_out = STDOUT_FILENO;

#define CONFIG_STACKTRACE
/** Print a backtrace of the current program state. */
void print_trace(void)
{
#ifdef CONFIG_STACKTRACE
	print_stacktrace(model_out);
#else
	void *array[MAX_TRACE_LEN];
	char **strings;
	int size, i;

	size = backtrace(array, MAX_TRACE_LEN);
	strings = backtrace_symbols(array, size);

	model_print("\nDumping stack trace (%d frames):\n", size);

	for (i = 0;i < size;i++)
		model_print("\t%s\n", strings[i]);

	free(strings);
#endif	/* CONFIG_STACKTRACE */
}

void assert_hook(void)
{
	model_print("Add breakpoint to line %u in file %s.\n", __LINE__, __FILE__);
}

void model_assert(bool expr, const char *file, int line)
{
	if (!expr) {
		char msg[600];
		snprintf(msg, sizeof(msg), "Program has hit assertion in file %s at line %d\n",
						 file, line);
		model->assert_user_bug(msg);
	}
}

#ifndef CONFIG_DEBUG

static int fd_user_out;	/**< @brief File descriptor from which to read user program output */

/**
 * @brief Setup output redirecting
 *
 * Redirects user program's stdout to a pipe so that we can dump it
 * selectively, when displaying bugs, etc.
 * Also connects a file descriptor 'model_out' directly to stdout, for printing
 * data when needed.
 *
 * The model-checker can selectively choose to print/hide the user program
 * output.
 * @see clear_program_output
 * @see print_program_output
 *
 * Note that the user program's pipe has limited memory, so if a program will
 * output much data, we will need to buffer it in user-space during execution.
 * This also means that if ModelChecker decides not to print an execution, it
 * should promptly clear the pipe.
 *
 * This function should only be called once.
 */
char filename[256];

void redirect_output()
{
	/* Save stdout for later use */
	model_out = fcntl(STDOUT_FILENO, F_DUPFD_CLOEXEC, 0);
	if (model_out < 0) {
		perror("dup");
		exit(EXIT_FAILURE);
	}
	/* an anonymous file: a name made from the pid clashed between
	 * processes in different pid namespaces (containers) sharing a working
	 * directory, and one process's O_TRUNC then left the other's output a
	 * run of NUL bytes */
	filename[0] = 0;
	fd_user_out = open("/tmp", O_TMPFILE | O_RDWR | O_CLOEXEC, S_IRUSR | S_IWUSR);
	if (fd_user_out < 0) {
		snprintf_(filename, sizeof(filename), "/tmp/C11FuzzerTmpXXXXXX");
		fd_user_out = mkostemp(filename, O_CLOEXEC);
		if (fd_user_out >= 0)
			unlink(filename);
		filename[0] = 0;
	}
	if (fd_user_out < 0) {
		perror("C11Tester: output capture file");
		exit(EXIT_FAILURE);
	}
	if (dup2(fd_user_out, STDOUT_FILENO) < 0) {
		perror("dup2");
		exit(EXIT_FAILURE);
	}

}

/**
 * @brief Wrapper for reading data to buffer
 *
 * Besides a simple read, this handles the subtleties of EOF and nonblocking
 * input (if fd is O_NONBLOCK).
 *
 * @param fd The file descriptor to read.
 * @param buf Buffer to read to.
 * @param maxlen Maximum data to read to buffer
 * @return The length of data read. If zero, then we hit EOF or ran out of data
 * (non-blocking)
 */
static ssize_t read_to_buf(int fd, char *buf, size_t maxlen)
{
	ssize_t ret = read(fd, buf, maxlen);
	if (ret < 0) {
		if (errno == EAGAIN || errno == EWOULDBLOCK) {
			return 0;
		} else {
			perror("read");
			exit(EXIT_FAILURE);
		}
	}
	return ret;
}

/** @brief Dump any pending program output without printing */
void clear_program_output()
{
	fflush(stdout);
	close(fd_user_out);
}

/** @brief Print out any pending program output */
void print_program_output()
{
	char buf[200];

	model_print("---- BEGIN PROGRAM OUTPUT ----\n");

	/* Gather all program output */
	fflush(stdout);

	lseek(fd_user_out, 0, SEEK_SET);
	/* Read program output pipe and write to (real) stdout */
	ssize_t ret;
	while (1) {
		ret = read_to_buf(fd_user_out, buf, sizeof(buf));
		if (!ret)
			break;
		while (ret > 0) {
			ssize_t res = write(model_out, buf, ret);
			if (res < 0) {
				perror("write");
				exit(EXIT_FAILURE);
			}
			ret -= res;
		}
	}

	close(fd_user_out);

	model_print("---- END PROGRAM OUTPUT   ----\n");
}
#endif	/* ! CONFIG_DEBUG */

/* exec*: the new image must get the real stdout back, not the file that
 * captures this process's program output (which is read and deleted by
 * the old image, so everything the new image printed, including its own
 * model's summary, was lost: Google Benchmark re-executes itself to turn
 * off ASLR).  If exec fails, the capture is restored.  Only the capture
 * is replaced: a child that put a pipe on its stdout (dup2 after fork, as
 * g_spawn_*_with_pipes does) execs with that pipe. */
namespace {
/** Is stdout the program-output capture file (or can that not be told)? */
static bool stdout_is_capture()
{
	struct stat a, b;
	if (fstat(fd_user_out, &b) != 0)
		return true;
	if (fstat(STDOUT_FILENO, &a) != 0)
		return false;
	return a.st_dev == b.st_dev && a.st_ino == b.st_ino;
}

struct StdoutForExec {
	int saved = -1;
	StdoutForExec() {
		if (model_out == STDOUT_FILENO || !stdout_is_capture())
			return;
		fflush(stdout);
		saved = fcntl(STDOUT_FILENO, F_DUPFD_CLOEXEC, 0);
		dup2(model_out, STDOUT_FILENO);
	}
	~StdoutForExec() {
		if (saved < 0)
			return;
		int e = errno;
		dup2(saved, STDOUT_FILENO);
		close(saved);
		errno = e;
	}
};
template <typename F> F real_fn(const char *name) { return (F)dlsym(RTLD_NEXT, name); }
}

typedef int (*execve_t)(const char *, char *const[], char *const[]);
typedef int (*execv_t)(const char *, char *const[]);
typedef int (*fexecve_t)(int, char *const[], char *const[]);

extern "C" int execve(const char *path, char *const argv[], char *const envp[]) {
	static execve_t f = real_fn<execve_t>("execve");
	StdoutForExec g;
	return f(path, argv, envp);
}
extern "C" int execv(const char *path, char *const argv[]) {
	static execv_t f = real_fn<execv_t>("execv");
	StdoutForExec g;
	return f(path, argv);
}
extern "C" int execvp(const char *file, char *const argv[]) {
	static execv_t f = real_fn<execv_t>("execvp");
	StdoutForExec g;
	return f(file, argv);
}
extern "C" int execvpe(const char *file, char *const argv[], char *const envp[]) {
	static execve_t f = real_fn<execve_t>("execvpe");
	StdoutForExec g;
	return f(file, argv, envp);
}
extern "C" int fexecve(int fd, char *const argv[], char *const envp[]) {
	static fexecve_t f = real_fn<fexecve_t>("fexecve");
	StdoutForExec g;
	return f(fd, argv, envp);
}

/* execl, execlp, execle: collect the arguments and use the vector forms */
#define EXECL_ARGS(arg, ap, argv) \
	size_t n = 1; \
	va_start(ap, arg); \
	while (va_arg(ap, char *) != NULL) n++; \
	va_end(ap); \
	char *argv[n + 1]; \
	argv[0] = (char *)arg; \
	va_start(ap, arg); \
	for (size_t i = 1;i <= n;i++) argv[i] = va_arg(ap, char *);

extern "C" int execl(const char *path, const char *arg, ...) {
	va_list ap;
	EXECL_ARGS(arg, ap, argv)
	va_end(ap);
	return execv(path, argv);
}
extern "C" int execlp(const char *file, const char *arg, ...) {
	va_list ap;
	EXECL_ARGS(arg, ap, argv)
	va_end(ap);
	return execvp(file, argv);
}
extern "C" int execle(const char *path, const char *arg, ...) {
	va_list ap;
	EXECL_ARGS(arg, ap, argv)
	char *const *envp = va_arg(ap, char *const *);
	va_end(ap);
	return execve(path, argv, envp);
}
