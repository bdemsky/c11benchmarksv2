# Gate 57: TI-50 (stop a run: outside signals, --time-limit)

Branch ti50, ce1f0a2 (`git diff next..ti50`).  Reviewer probes are in
/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate57/
(reaped.c, lastexec.c, later.c, daemon.c).  They are built like run.sh does
(`clang-21 -O1 -g -fpass-plugin=$CDSPASS X.c -L. -lmodel -lpthread`).

Verdict: **not ready to merge.** There are three majors.  The core mechanism
works: the stop flag, a stop after the current execution, an abandon on the
second signal or after the grace, counts that stay right when the abandon
happens at execution 20, and no cost per action.

## Majors

### M1: a signal that arrives during the run's last execution gives a second summary that is wrong, and changes the exit status
`stop_cut` records `stop_cut_sig` only when `more` is true.  If the run
would have ended anyway, `model_stop_done()` is never called.  `mStopSig`
is still set and `mStopDone` is still 0, so the first process's
`child_ended` goes on to call `model_stop_abandoned_summary()`.  The output
has two summaries.  The second one says "execution N+1 abandoned (a second
signal)", which is false (only one signal was sent).  It also says the run
was cut short ("fewer executions…", or "-g: NOT exhaustive" when -g finished
its exploration), and the exit status becomes 128+sig instead of the run's own.

Reproducer: lastexec.c, where one execution takes about 3 s.
```
setsid -w bash -c "C11TESTER='-x 1' gnutimeout --preserve-status -s INT 1 ./lastexec"
```
Output:
```
******* Model-checking complete: ******* / Total executions: 1
C11Tester: run interrupted by SIGINT (from outside the run): execution 2 abandoned (a second signal), not counted; fewer executions than asked for ran
******* Model-checking complete: ******* / Total executions: 1
rc=130
```
reaped.c with `-x 3` shows the same thing at execution 4.  Fix: when the
run ends on its own, call `model_stop_done()` (or clear `mStopSig`) in
finishRunExecution.  Also have `child_ended` take the abandoned branch only
when the child did not exit through `snapshot_run_exit`.

### M2: when a window is interrupted, the output still says "window: exhaustive"
Reproducer: lastexec.c (L = the pthread_create line, 7).
```
setsid -w bash -c "C11TESTER='-x 50 --window-at=lastexec.c:7' gnutimeout --preserve-status -s INT 3 ./lastexec"
```
Output:
```
C11Tester: run interrupted by SIGINT (from outside the run) after execution 6; -g: the exploration is NOT exhaustive
...
C11Tester: window: opened in execution 1 after step 0 (0 prefix events); 6 window executions (complete 6, blocked 0, pruned 0, buggy 0)
C11Tester: window: exhaustive
```
The same run without the signal had still not finished when it was killed at
300 s, so its window exploration is far larger than 6 executions.  The window summary has to know that the stop cut it
short.  `--time-limit` with a window hits the same path.

### M3: a sender that the program started, if already reaped, counts as "outside" and stops the run
`stop_external` treats a failed `/proc/<si_pid>/stat` read the same as
reaching pid 1 (`p = -1`, so `p <= 1` returns true).  When the program's
helper sends the signal and is reaped before the handler runs, the
program's own SIGTERM stops the run, at random.  For example,
`system("/bin/kill -TERM <pid>")`: the sh reaps /bin/kill right away.
`SIGCHLD=SIG_IGN` with a child that does `kill(getppid()); _exit()` has the
same race.

Reproducer: reaped.c (it has a SIGTERM handler and sends to its real pid
through `system("/bin/kill …")`).
`C11TESTER="-x 3 -v1" ./reaped`, run 6 times: 4 of the 6 runs printed
"run interrupted by SIGTERM (from outside the run)" and exited 143.  The
program's handler should have run.  (Two of those 4 runs also show M1.)
A related case: a daemonized (double-forked) descendant is reparented to
init or a subreaper, so the walk also counts it as outside.  I could not
show that case end to end, because libmodel's fork sets
PR_SET_PDEATHSIG on the grandchild, which kills it.  Suggestion: if the
sender cannot be found, count it as outside only when the program has
never forked or exec'd a child (pipe.cc knows this); otherwise count it as
the program's.  Make the first process a PR_SET_CHILD_SUBREAPER so that
reparented descendants stay inside the tree.

## Minors
- --time-limit does nothing with `-n` (fork_loop returns before it), and nothing warns about it.
- The deadline is counted from the first snapshot, not from process start, so time spent before the first atomic is not counted. Document this.
- The abandoned summary returns EXIT_SUCCESS for --time-limit, so it drops `controller_exit_status()` (a replay script's failures, a failed recorder) and the program's noted exit status.
- If the second signal is handled on a real thread the program made itself (`!model_own_ktid()`), the execution is not abandoned.
- A program that keeps SIGINT or SIGTERM blocked (the sigwait/signalfd server pattern) never sees a Ctrl-C stop the run. This is documented, but a stuck run then needs SIGKILL.
- PID reuse during the /proc walk can count an outside sender as inside (theoretical).
- A signal sent to the program's getpid() by an outside tool that the program spawned goes to p0 (vpid, TI-45), not to the execution. This predates TI-50 and is not this diff's bug, but it is how probes like reaped.c have to be written.

## Checked, no issue found
- Ctrl-C and terminal SIGHUP (SI_KERNEL) count as outside. A group-wide signal reaches each process once, so nothing is abandoned on the first one.
- The program's raise() and a living child's kill() are the program's (stop-run-own).
- Timer and SI_TIMER signals are not counted as outside.
- Sessions are excluded.
- The handler is async-signal-safe: raw syscalls and a CAS on shared memory.
- No cost per action: the changes are only in the finish paths and in sig_apply.
- The time limit uses a pidfd on the execution process. If the program forks, that does not matter. If it execs, the pidfd stays valid.
- In nested levels, SIGKILL of the outer child reaches the inner ones through PDEATHSIG.
- `later.c` (execution 20 spins forever) with `--time-limit=2`, in both -x and -g: "execution 20 abandoned… not counted", Total 19, and -g says NOT exhaustive. Counts are consistent.

## Test runs
- `CDSPASS=lib-next/libCDSPass.so test/regress/run.sh`: 1855 passed, 0 failed (this matches the author).
- `test/hybrid/fork-replay.sh`: 56 passed, 0 failed.
- None of the 20 new checks cover a signal during the last execution, a window being stopped, or a sender that has already exited. Add a regress test for each of M1, M2 and M3.
