# Gate 56: TI-45 (branch ti45 b67ad1b vs next 7ffb04b)

Verdict: **2 majors**. Both are small fixes. Everything else is minor.

Test runs (CDSPASS=lib-next/libCDSPass.so, worktree's libmodel.so): regress run.sh 1823/0, fork-replay 56/0 (both reproduce the author's numbers). Neither suite covers a program fork child's getpid or a sync handler's si_pid.

Reproducers are in /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate56/ (forkpid.c, sigent.c, ctorpid.c).
Build them with `clang-21 -O1 -g -fpass-plugin=$CDSPASS X.c -L$WT -lmodel -lpthread` and run them with `C11TESTER=-x2`.

## Major 1: a program's forked child sees the parent's virtual pid, and its kill(parent) signals itself

`vpid` is a static, and it is kept across the program's `fork()` (pipe.cc fork sets `model_forked_child` but never resets vpid).
- In the child, `getpid()` returns the parent's id.
- In the child, `program_pid_kernel(parent_pid)` maps the parent's id to the child's own real pid.

So a child that signals its parent with a saved `getpid()` signals itself. This is the usual `kill(parent, SIGUSR1)` and `kill(ppid, ...)` readiness pattern; daemons and test harnesses do the same with pidfiles and `getpid() != saved_pid` fork detection (OpenSSL, Python, and so on).

forkpid.c: register a SIGUSR1 handler, `parent = getpid(); fork();`; the child prints getpid() and does `kill(parent, SIGUSR1); _exit(7)`.

| library | child's getpid | parent got SIGUSR1 |
|---|---|---|
| lib-next | `child getpid=1447071 parent=1447069 differ` | 1 |
| ti45 | `child getpid=1447088 parent=1447088 SAME` | **0** (the child signalled itself) |

Fix: in the child branch of `fork()` (r == 0, where `model_forked_child` is set), clear the mapping (`vpid = 0`, or set it to `real_getpid()`), so that the child sees its own real pid and the parent's virtual id is no longer mapped. A cleaner alternative is to map only when `!model_forked_child`. Add the test as a regress test.

## Major 2: a synchronous self-signal's `si_pid` is the real pid, not getpid()

`kill(getpid(), sig)` is mapped to the real pid, and the kernel's siginfo is handed to the sync handler unchanged. So `si->si_pid` is the execution process's real pid:
- it differs from `getpid()`, which held before this diff;
- it differs between executions and between a recording and its replay. That is the nondeterminism TI-45 removes, and it comes back through siginfo.

Only the async/queued path was changed (`si.si_pid = program_pid()` in model_sig_boundary).

sigent.c (SA_SIGINFO handler records `si_pid`, then `kill(getpid(), SIGUSR1)`), ti45 -x3:
```
si_pid=1457644 getpid=1457640 MISMATCH
si_pid=1457646 getpid=1457640 MISMATCH
```
Programs that accept only self-sent signals (`si_pid == getpid()`) drop them.

Fix: in sig_trampoline, when `self` is true (SI_USER/SI_TKILL from real_getpid()), rewrite `si->si_pid = program_pid()` before running the program's handler.

TI-8 classification is otherwise correct: the `self` test uses real_getpid() and the kill is redirected to the real pid, so a self-kill is still sync.

## Minors (one line each)

- Entropy is identical in every execution of a run (the key is the seed only, and each execution forks from the snapshot): sigent -x3 gave `getrandom=ce3039e0` three times, and seed 5 gave `991d9755`. Diversity therefore exists only across seeds, not across executions. Consider keying by (seed, execution number), which the script already records.
- open()+read of /dev/urandom works (n=4) but is still the kernel's and non-replayable (documented).
- `fileno()` on the fopencookie stream returns -1, so a program that does fopen("/dev/urandom") and then read(fileno(f)) breaks.
- syscall(SYS_getrandom) ignores EFAULT and flags and returns `b`, even with a NULL buffer (it would crash in libmodel instead of returning EFAULT).
- getrandom/getentropy/getpid/fopen(urandom) before the model starts call createModelIfNotExist. A constructor's getpid works (ctorpid.c: ctor_pid == main's getpid, matching across executions). But an LD_PRELOADed allocator that calls getrandom/getpid from inside its own malloc init (mimalloc uses syscall(SYS_getrandom)) would start the model re-entrantly inside the allocator. Not reproduced; worth a guard (`inside malloc` / not before libmodel's constructor ran).
- The handler's siginfo for a queued (async) self-signal now says program_pid(), but a sigqueue from a forked child to the parent arrives with the child's real pid (follows from major 1).
- getppid, /proc/<vpid> and pidfd/waitid on the vpid are not mapped (documented); `/proc/<getpid()>/...` opens of p0's /proc go to p0 rather than the execution's process. Programs that build "/proc/%d/..." from getpid() (rather than /proc/self) read p0's state: stale maps/status/fd. This is worth mapping in the open/openat wrapper later.
- The main thread's gettid() via glibc's inline syscall (not syscall()) is still the real tid, so it differs from syscall(SYS_gettid) (pre-existing).
- Performance: getpid is now a plain load (cheaper than before). syscall() gains one switch, and fopen gains one string compare. No hot-path cost.
- libmodel grep: no remaining getpid()/SYS_getpid/gettid uses outside vpid.cc and real_getpid. Fine.
