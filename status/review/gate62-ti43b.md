# Gate 62: ti43b (TI-43, pipelined fork + barrier SAVER filter)

Verdict: **one major** (M1). Everything else passes.

## Tests
- test/regress/run.sh, all 526 files (CDSPASS=lib-next): all passed, 0 failed. Run as 8 xargs chunks, so SIGINT was not ignored.
- test/hybrid/fork-replay.sh: 58 passed, 0 failed.
- test/trust/compare.py on GenMC's barrier tests (synthetic/barrier1-5, barrier-det, barrier-lock, barrier-transc, data-structures/barrier, wrong/barriers/*): 18 OK; 1 SKIP (barrier2 N=5, GenMC timed out).
- Parent SIGKILLed mid-run, and `--time-limit`: no processes left behind.

## M1 (major): the next execution starts while the previous execution's process is still alive and holds its kernel resources
`fork_roll_back` posts the next ticket and only then calls `_Exit`. The kernel's exit tears down the address space (`exit_mm`) before it closes the files (`exit_files`). So during the slow part, the one the pipeline overlaps, execution N still holds every descriptor it opened, plus its flock, OFD and POSIX locks, sockets and bound ports, pipe ends and so on. Meanwhile N+1 is already running program code. Before this change, the parent forked N+1 only after `waitpid(N)`.

As a result, an execution can see a lock or port held by a previous execution, and this changes program behaviour. A lock-file or server program that binds a fixed port would get EWOULDBLOCK or EADDRINUSE and take a different path, or report a false bug.

Repro: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate62/flk3.c. After a thread create/join, it uses raw syscalls to open a lock file, `flock(LOCK_EX|LOCK_NB)`, check whether the previous execution's pid is alive, and log the result. It then touches 200 MB. Run with `C11TESTER='-x 8'`:
- ti43b: `alive 1` in 7 of 7, and `busy 1` in 4 of 7.
- next: `alive 0 busy 0` in all of them.

Suggested fix: close every descriptor before `go_post` (`close_range(0, ~0U, 0)`, since the process is about to `_Exit` anyway). That releases the fd-bound locks and sockets and keeps most of the overlap, because the mm teardown is still overlapped. Other alternatives:
- post the ticket from the parent after `waitpid`. This keeps the fork overlap but loses the exit overlap.
- accept the rest (SysV SEM_UNDO, the program's children) as documented.

## Checked, no finding
- **Q1, stale state:** both processes are forked from the same idle parent state. Between the two forks the loop changes only its own variables and `currSnapShotID`, which is shared and constant at level 0. Everything the next execution depends on (the TrustDriver, the ModelChecker's counters and seed, `merged_blocks` set up by `merged_init` before the snapshot) is in the shared model heap and is read after `go_wait`. Process memory is a copy of the same snapshot as before. Input offsets are restored after `go_wait`.
- **Q2, signals:** the waiting process discards only signals that were delivered while it waited. Those include process-group or terminal signals, which also reached the running execution and the parent. The TI-50 stop is recorded in shared memory by the run root's handler, so discarding it is safe. A signal that arrives between the discard and the mask restore is delivered after the restore, to the new execution, which is correct.
- **Q3, leaks:**
  - crash, run end, abandon, time limit, `-x`: `mGo` is not advanced, so the waiting process is SIGKILLed and reaped.
  - parent killed: the waiting process has PDEATHSIG set and checks `getppid`.
  - a waiting process that orphan reaping already reaped: its status is kept.
  - the program's forked children run natively and never reach `fork_roll_back`.
- **Q4, SAVER:** the wait loop breaks exactly when `now >= end`, and `arrived` only grows within a round. So any read below `end` only loops again (it blocks under park), and the filter removes only blocked graphs. compare.py counts match GenMC. I did not repeat the author's hash-set identity check.

## Minors
- m1: if the fork of the waiting process fails, `ticket++` still runs. This is harmless, because the next iteration takes the non-pending path and `go_post(cur)` stores the ticket directly.
- m2: the waiting process discards a second terminal SIGINT that arrives between `go_post` and its sigtimedwait loop, so the second-signal abandon (`stop_seen`, kept per process) can need a third signal. Rare.
- m3: a program-wide `kill(0, SIGSTOP)` or `kill(-1, …)` from an execution now also reaches the waiting process. SIGSTOP cannot be blocked, so the next execution would stay stopped.
