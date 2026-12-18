# Gate 13: thread exit(), runtime fds, OOM messages, compare.py streaming (branch fix11-misc)

Diff reviewed: `git diff 16133cd..fix11-misc` (1fc3b2b, 0935960, b304bfd, 9af115d, 13999fa, 84b7cfb).
Worktree libmodel.so was up to date with HEAD (`make -n`: nothing to do). Pass: lib-next/libCDSPass.so.
Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate13/
(the reproducers are `*.c`/`*.cc`; build with `build.sh`, run with `run.sh exe "opts" [libdir] [tmo]`).

## Verdict

**No majors.** I found nothing that gives a wrong bug verdict, a hang or a crash on a realistic program. The
findings below are minors and constraints.

## Regression suite and parity

- `CDSPASS=lib-next/libCDSPass.so test/regress/run.sh`, run in full: **619 passed, 0 failed**.
- compare.py, old (16133cd) and new, on genmc `tests/correct/litmus` and `data-structures`: **identical**.
  Both give OK 184, OK* 1, SKIP 5, FAIL 3. The 3 FAILs are the same compile failures in both versions.
- Big output (`big/big.c`, a -g run that prints over 32 MB):
  - the old `c11_run` returns `c11tester output over 32 MB`;
  - the new one returns the right counts (`complete 2, buggy 0`).
  - The gate-12 minor is fixed.
- Timings, worktree against lib-next (3 reps each):
  - bm_atomic (4 threads, 2000 RMW/load/plain ops each, -x50): 2.24 s against 2.24 s;
  - cdschecker linuxrwlocks (-x2000): 1.95 s against 1.94 s;
  - linuxrwlocks -g: 0.022 s against 0.022 s.
  - The OOM checks cost nothing measurable.

## Exit semantics (TI-18): tested cases

Every case below was run with -x (randomized execution) and -g. Each one finished: no hang, no crash, no false
deadlock and no false bug. The baseline (lib-next) hangs on m_two (two threads exit).

| Case (reproducer) | Randomized execution | -g |
|---|---|---|
| exit while 2 threads wait on a condvar (a_condvar) | 20/20 complete | 4 complete, 2 blocked (spin), 0 bugs |
| exit holding a rdlock or a wrlock, another thread wrlocks (b_rwlock, `WR=1`) | complete | complete or blocked, no deadlock |
| exit() inside an atexit handler that runs in the exiting thread (c_atexit_exit) | h2, h1, h0 run in order; status 5 | same |
| exit in a thread racing with main's return; main's handler has atomics (d_race_main) | both orders; no hang | both; "hm" runs once |
| exit from a detached thread (e_detached) | ok | ok |
| exit in a thread that main joins (regress exit-thread-join, -assert) | ok | the join never returns |
| a handler (function-local static C++ object) races with a running std::thread (f2_static) | race reported, 300 executions, no crash | `[BUG] Data race (read in thread 2 / write in thread 3)` |
| a handler blocks on a mutex held by a thread that joins the exiter (o_handler_dl) | Deadlock (right: natively a hang) | Deadlock (right) |
| two threads call exit at once (m_two) | ok (baseline hangs) | ok |
| handlers run again in every execution (i2_each: a counter in the handler) | `handler 1` in every execution | same |
| an atexit handler that calls exit(), running in main's own exit (p_main_handler_exit) | same as baseline | same as baseline |

-g soundness:
- `exitcalled` is set only after the handlers have run. So a deadlock inside a handler is still
  reported (o_handler_dl).
- After the exit, a deadlock among the remaining threads is not reported. That is right: the process ends.
- Main's code after a join of the exiter never runs. The exiter's held mutexes stay held.

## Minors

1. **on_exit() handlers and thread_local destructors never run on a thread's exit.**
   - `__cxa_finalize` runs only `ef_cxa` entries, so `on_exit` handlers (`ef_on`) are skipped.
   - `__call_tls_dtors` is not called.
   - Natively, exit runs both. Reproducers: j_onexit (`on_exit st=7` never printed, in either mode) and
     l_tls (`tls dtor` never printed).
   - This can only lose behaviour (missed races in such handlers). It never gives a false bug.
2. **-g: a thread's exit after main has returned runs the handlers registered before the model started.**
   - These are static C++ destructors and atexit() called before the first model operation.
   - Main's glibc exit has already freed the original `modelexit` entry, so `__cxa_finalize(NULL)` in the
     exiting thread runs past it to the end of the list (n_after_main: `hm` and `~G` run, in thread 2).
     Then exit falls through to the direct `modelexit()` call.
   - No crash: libmodel registers no `__cxa_atexit` destructors (0 calls in libmodel.so).
   - Natively, main's exit would run these handlers, so the effect is not wrong. But it is inconsistent:
     static destructors run only in this one interleaving, and in the wrong thread for the race detector.
   - Suggestion: stop `__cxa_finalize` at the model's boundary, for example with a sentinel handler, or a
     flag set by the first `modelexit` call.
3. **Two concurrent exits, randomized execution.**
   - The second exiter reaches its `modelexit` (the first one's handlers freed its entry) and ends the
     execution while the first exiter is still inside a handler (m_two exec 4-6: `h` printed, `h2` not).
   - With glibc ≥ 2.41 natively, the second exit blocks and the first one's handlers finish. The reported
     status is the second one's.
   - `exit_status` is a single static, so in -g an interleaving can also attribute the wrong status to a
     thread. This only affects the message.
4. **Status message.** `exit(256)` reports "status 256" (natively 0) and is printed as nonzero without -v.
   `exit(-1)` reports -1 (natively 255). This is cosmetic: report `status & 0xff`.
5. **quick_exit() from a thread** (g_quick) ends the whole run silently: rc 0, no "Model-checking complete",
   no counts.
   - This is the same in lib-next. quick_exit is not wrapped: at_quick_exit handlers run, then `_exit(0)`
     ends the execution process, and the parent `_Exit(EXIT_SUCCESS)`s.
   - It is the documented `_exit` behaviour, but a silent rc-0 "pass" is easy to misread in scripts.
   - Suggestion: when an execution process exits with status 0 without ending the execution, have the
     parent print that the run was cut short. Or wrap quick_exit and end the execution as exit does.
6. **-g: executions cut off by a bound after an exit count as complete.** The `exitCalled()` branch in
   `finishRunExecution` precedes the `has_assume_blocked` and `isCutOff` checks. This changes counts only,
   not verdicts.
7. **fd protection: visible differences from native.**
   - `close()` of a runtime fd the program never opened returns 0 (natively EBADF): fd1 `MODE=dup`,
     `close 1019 = 0`.
   - The model's fds still appear in /proc/self/fd (`0 1 2 3 1016 1017`).
   - `F_DUPFD` with minimum 1016 gives 1020, not 1016.
   - After the program lowers RLIMIT_NOFILE below 1016 and closes everything, the model's fds are moved
     to the bottom of the table (3, 4), so the program's next open gets 5, not 3 (fd1 `MODE=lower`).
   - None of these hang or lose model output.
8. **RLIMIT_NOFILE < 64 at start: the old placement is used** (model fds 3 and 4, the program's first fd
   is 5; ulimit -n 8/10/16/63).
   - It works, and closefrom/close_range then "pretend" correctly (`cr` mode: fds kept, rc 0).
   - The threshold of 64 is not in the doc ("below min(RLIMIT_NOFILE, 1024)"), and `lim - 2` would work
     down to about 8.
   - With limit 64, the regress fd-close-all dup2 loop gets 2 EBUSYs, because there is no room. That is
     inherent.

## Constraints (pre-existing, not introduced here)

- Handlers registered before the model starts (all static C++ destructors, and atexit before the first
  model op) never run, at a thread's exit or at main's. So the "static destructor races with a running
  thread" case is only exercised for handlers registered after the start (function-local statics, atexit
  called later). f_static (a global object) shows no destructor; f2_static (a function-local static) does.
- `_exit`, `_Exit` and `quick_exit` end the run.
- Raw `syscall(SYS_close/SYS_dup2, ...)` skips the fd wrappers.

## fd protection: what works

- First program fd is 3 (rlimit ≥ 64).
- closefrom, close loops up and down, close_range(3, ~0), close_range(1000, ~0), close_range(1016, 1016),
  dup2/dup3 onto 1016/1017/1018: the model fds move and output continues.
- Raising the rlimit mid-run: fine.
- fork child closefrom + print + _exit: fine.
- Exec'd child: `/proc/self/fd` shows only `0 1 2 3`. The model fds are CLOEXEC and no longer leak.

## OOM

- regress oom-shadow passes.
- `model_realloc(p, 0)` returning NULL is excluded (size 0).
- `model_oom` and `shadow_oom` format into a stack buffer and do not allocate.
- No hot-path cost (timings above).
