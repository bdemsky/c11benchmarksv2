/* debug aid only: print a backtrace on SIGABRT (core dumps are disabled in dk) */
#include <execinfo.h>
#include <signal.h>
#include <unistd.h>
static void h(int s) { void *b[64]; int n = backtrace(b, 64); write(2, "\n=== SIGABRT backtrace ===\n", 27); backtrace_symbols_fd(b, n, 2); _exit(134); }
__attribute__((constructor)) static void init(void) { signal(SIGABRT, h); }
