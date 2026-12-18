# Gate 6, runtime (wt-fix6-rt, fix6-rt = next..b1b95f7), 2026-12-10

S = /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate6
Build+run: `[C11=<libmodel dir>] [EXTRA=-D..] [SUF=..] [TMO=s] $S/b.sh file "<opts>"...` (same compile
line as test/regress/run.sh: clang-21 -O1 -g, lib-next/libCDSPass.so, GenMC shim for C; runs under
`ulimit -v 8000000` and `timeout -s KILL`; C11 defaults to wt-fix6-rt, base = wt-next). Tree not modified.

Regression suite: `CDSPASS=.../lib-next/libCDSPass.so test/regress/run.sh`: 452 passed, 1 failed
(randomized execution-timed-lock-prompt.c [-x 30], "rwlock rc=0 after 2501 ms"; a timing test, run under load; it passes
alone twice on fix6-rt and on wt-next, so it is flaky, not a regression).

Summary: 1 major (a regression of the new fork code), 1 minor. Also 1 major and 1 minor that are older
than this branch (wt-next behaves the same), listed separately.

## Major

1. Both modes: a forked child that ends with `exit()` (or returns from main) now exits with status 127.
   A parent that checks the child's status then reports a false bug.
   pipe.cc fork() sets model_forked_child, and model.cc switch_thread `_exit(127)`s on any model action
   in the child. But `exit()` runs the model's own atexit handler, threads.cc `modelexit()`
   (registered by initMainThread), which calls `switch_thread(THREAD_FINISH)`. So every child that
   leaves through exit() is killed with 127 and prints the "made a model action" warning, even when the
   program did no model action in the child. The new regression tests (fd-fork-child-native.c,
   fd-pipe-full-escaped.c -DFORK) only pass because their children call `_exit()`. `exit(0)` at the
   end of a child is the usual pattern: a test harness, a worker process, or a failed exec followed by
   `exit(1)`.
   Repro: $S/fk2.c (main creates and joins one thread, then forks; the child calls `exit(0)`; the
   parent asserts `WIFEXITED && WEXITSTATUS == 0`. Natively it is clean.)
   `EXTRA=-DV=0 SUF=0 $S/b.sh $S/fk2.c "-x 3" "-g"`
   ```
   == [-x 3] (wt-fix6-rt)
   C11Tester: WARNING: a forked child process (pid 540852) made a model action (an atomic access, lock or thread operation), which cannot be checked there; the child exits with status 127
   OUT status=127
     [BUG] Program has hit assertion in file fk2.c at line 22     (all 3 executions)
   == [-g] (wt-fix6-rt)
   C11Tester: WARNING: a forked child process (pid 540884) made a model action ...
   OUT status=127
     [BUG] Program has hit assertion in file fk2.c at line 22
   TruSt: complete executions: 0 ... TruSt: buggy executions: 1
   ```
   On wt-next (`C11=/home/bdemsky/mc/benchmarks/wt-next ...`), -g is clean (complete 1, buggy 0; the
   child prints a second summary). -x hangs (killed at the timeout). So under -g this is a new false
   bug, and under -x a hang has become a false bug.
   The same happens with `printf` + `exit(0)` in the child ($S/fk1.c V=2). V=1 of $S/fk2.c (printf and
   then `_exit(0)`) is clean.
   Fix idea: modelexit (and any other model atexit/TLS-destructor hook) returns at once when
   model_forked_child is set.
   Related, by design (documented in the doc), but worth knowing: a child that takes a pthread mutex
   ($S/fk1.c V=0) or does one atomic RMW (V=1) also exits 127. Under -g this turns a run that wt-next
   counted as blocked into a reported bug (`EXTRA=-DV=0 SUF=0 $S/b.sh $S/fk1.c "-g"`: fix6 buggy 1,
   wt-next buggy 0 / blocked 1).

## Minor

2. Both modes: a failing assertion in a forked child is silent. The new warning wrongly says that the
   child "made a model action". The shim's assert calls model->assert_user_bug, whose switch_thread hits
   the 127 exit. No [BUG] is printed, and the child exits 127 instead of being killed by SIGABRT.
   wt-next was silent too, so the missed bug itself is not new; the message is new and misleading.
   Repro: $S/fk4.c (child: `assert(x == 2)` with x == 1)
   `PAT=. N=30 $S/b.sh $S/fk4.c "-x 1" "-g"` gives the 127 warning, then "Number of buggy executions: 0"
   in both modes; the parent prints `OUT exited=1 st=127 sig=0`.

## Older than this branch (wt-next behaves the same)

A. Major, both modes: after a failed assertion, a later blocking read of a modelled pipe hangs the
   tool. After model_assert, the thread goes on running the program; the next read() finds the channel
   unmodelled and blocks in the kernel (`anon_pipe_read`; gdb: main -> __libc_read). The same program
   with a condition-variable wait instead of the pipe read reports the bug normally ($S/asr3.c).
   I found this while testing the new pipe code: $S/pw.c with -DNR=1 -DREC=70000 is a correct finding
   (two writes larger than PIPE_BUF do interleave), but the run then hangs instead of reporting it.
   Repro: $S/asr2.c (a thread writes a byte after usleep; main does `assert(z == 1)` with z == 0, then
   `read()`s the pipe)
   `EXTRA=-DZV=0 SUF=bad TMO=20 $S/b.sh $S/asr2.c "-g"`: exit=124 (killed), no output. The same holds
   for `-x 3` ($S/asr.c, `TMO=20 $S/b.sh $S/asr.c "-x 3"`: exit=124) and for C11=wt-next. With
   -DZV=1 (assertion passes): -x 3 is clean.

B. Minor, -g: a `pthread_spin_trylock` (or `pthread_mutex_trylock`) busy loop never finishes.
   With -b 200 it still had not finished after 60 s. This is the existing trylock-loop behaviour: each
   failed trylock is another read to explore. Spinlocks now inherit it; before, a false race was
   reported at once. In randomized execution it is clean.
   `EXTRA=-DV=0 SUF=0 $S/b.sh $S/sp.c "-g"` and `$S/b.sh $S/mt.c "-g"` (the pthread_mutex_trylock loop,
   wt-next too): killed at the timeout.

## Checked, not findings
- Static kinds: std::recursive_mutex lock_guard nesting, try_lock by the owner,
  recursive_timed_mutex::try_lock_for by the owner, and condition_variable_any with a recursive mutex
  ($S/rm.cc V=0..3) are clean in -x 30 and -g. PTHREAD_ERRORCHECK_MUTEX_INITIALIZER_NP gives EDEADLK on
  relock and EBUSY on trylock, and a static recursive mutex unlocked by a non-owner gives EPERM ($S/ec.c):
  clean in -x 50 and -g.
- Spinlocks ($S/sp.c): a zero spinlock without init (V=1), and spinlocks in malloc'd memory freed and
  re-initialized at the same address (V=2): clean in -x 30 and -g. A trylock spin (V=0) is clean in
  -x 30 (see B for -g).
- Full pipes: one writer, 4 blocks of 40000 bytes and 1 of 140000 bytes, data checked byte by byte
  ($S/pw2.c): clean in -x 3 (wt-next hangs). 70000-byte and 2x50000-byte writes with large reads
  ($S/pw3.c): -g 11 complete / 9 complete, -x 10 clean. Two writers of 4 KiB records into a pipe
  pre-filled to 63000 bytes ($S/atom.c): PIPE_BUF atomicity holds (-g 532 complete, buggy 0; -x 30
  clean). With 6000-byte records, the interleaving is found in both modes. EPIPE wakeup of a blocked
  writer when the reader closes ($S/epipe.c): clean in -x 30 and -g.
- Forked children: a child that polls, selects and reads its parent's byte, then `_exit`s ($S/fk3.c):
  clean in both modes. Parent writes 1 MB to a forked reader, from main or from a thread, with or
  without a sleeping poller ($S/fkw.c, $S/fkw2.c): clean in both modes (wt-next: segfault, SIGPIPE
  abort). Randomized execution prints the "waits in the kernel" warning in each execution. posix_spawn'ed `wc -c`
  fed 200 KB, with and without closing the parent's read end ($S/spawn.c V=0,1): clean in both modes.
- A non-blocking writer waiting with poll/select/epoll POLLOUT ($S/nbp.c): clean in -x 5. -g prints
  "replay mismatch" and times out, but wt-next does the same.

## Triage (coordinator, 2026-12-10)
Rerun by me: 1 (fk2 V=0: status=127 + false assertion, -x and -g) and A (asr.c -x 3: killed at timeout) confirmed.
- 1 MAJOR, 2 minor (message): back to the fix6-rt fixer.
- A MAJOR (pre-existing): dispatched with fix6-rt: after a bug, a blocking read of a modelled pipe must not hang in the kernel.
- B constraint: an unbounded trylock busy loop under -g is the same as pthread_mutex_trylock (mt.c); not dispatched.
