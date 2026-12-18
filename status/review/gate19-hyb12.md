# Gate 19: hybrid step 12, fd model in windows (branch hyb12-fd)

Reviewed `git diff 16748a1..hyb12-fd` (93711e1, f17d842, fee1d3b, 49a8a95) in /home/bdemsky/mc/benchmarks/wt-hyb12.
The libmodel.so in the worktree is current (`make -n` would only rebuild README.html). Baseline: lib-next (16748a1).

Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate19/
- `repro/`: the reproducers.
- `b.sh`, `r.sh`: build and run helpers (`r.sh old|new exe "opts"`).
- `reg-new-shard.0*.out`: the regression run.
- `g/result.txt`: the GenMC-corpus `-g` comparison.
- `gfd-result.txt`: the fd-program `-g` comparison.
- `oracle-*.out`: the window-oracle runs.
- `timing.txt`: the timings.

## Verdict

**Not ready: 3 majors.**

- **M1** is new with this diff: false deadlocks in randomized execution's poll, select and epoll_wait.
- **M2** is old, but this diff claims to fix it.
- **M3** is a speed regression of about 22% on one pattern: a timed poll while another thread keeps writing.

Everything else checked out:
- **Regression suite:** 816/816.
- **Window oracles:** all pass.
- **`-g` counts:** identical to the baseline.
- **Fork vs replay:** identical.
- **fd numbers, flags and leaks:** fd numbers and the CLOEXEC/NONBLOCK flags are preserved, and there is no fd leak across 1000 window executions.
- **Speed:** standard programs are within 1%.

## What passed

- **Regression suite:** run.sh in full, with CDSPASS=lib-next/libCDSPass.so and the worktree's libmodel: **816 passed, 0 failed** (5 shards).
- **Window oracle `--fd --fork-replay`:** 90 windows, 0 failed. Fork and replay gave 1172 identical window-execution scripts; there were 2 granted-wait executions, both redundant.
- **Window oracle, default with `--fork-replay`:** 150 windows, 0 failed. Fork and replay gave 1537 identical scripts.
- **Window oracle `--park`:** 331 windows, 0 failed.
- **`-g` counts, baseline vs new:**
  - The 58 regress programs that use pipes, eventfds or poll: all identical.
  - The GenMC corpus (`tests/correct` and `tests/wrong`, 564 variants): all 477 that my harness compiles are identical. The 87 that fail to compile need extra flags; the failure has nothing to do with libmodel.
  - **The author's compare.py "184 OK" was not the full corpus.** It matches the earlier gates' subset (`litmus` and `data-structures`).
  - Since `-g` output is identical to the baseline, a GenMC comparison would also match the baseline.
- **F5 copies** (`wfull.c`, window steps 1 to 69, every one clean):
  - a pipe filled to exactly 64 KiB with a non-blocking write end (EAGAIN in each window execution, all bytes intact through a dup'd read fd);
  - a pipe whose read end is closed but still holds data (EPIPE);
  - a semaphore eventfd;
  - an epoll instance whose `data.ptr` values are preserved;
  - CLOEXEC set on one end only, and on the epoll fd: preserved;
  - O_NONBLOCK on one end only: preserved;
  - fd numbers: unchanged.
- **fd leaks:** a window with 1000 executions (`wleak.c`) shows the same /proc/self/fd count (12) at the end of all 779 complete executions.
- **Refusals:**
  - Correct for a socketpair, a FIFO opened after the model started, and a pipe whose forked child is still alive (from the regress tests).
  - The /proc peer scan costs about 2 ms per refusal with 663 processes on the machine.
- **poll/select/epoll semantics:**
  - Timeouts of 0, a positive value and -1 work in both modes.
  - epoll_wait with maxevents 1 and 2 fds ready works.
  - A mix of modelled and untracked fds works in both modes.
  - EINTR from SIGALRM during a read or a poll loop works.
  - `-g` counts on `pollg.c` match the baseline (7 complete, 1 blocked).
  - **CK_TIMEOUT never makes a timed poll return early.** In randomized execution it expires only after the virtual clock passes the deadline. As in the baseline, randomized execution never shows "the timeout expired before the write" (`pollg.c`: N=0 in 0 of 300 executions, both libs). `-g` does show it.
- **Randomized execution wake-ups that work** (both libs, 100 executions each): a fork child writing, fcntl O_NONBLOCK changes, a dup then close of a write end, close_range of the last writer, splice, an fdopen'd FILE, and blocking reads after readv, splice or vmsplice.
- **Speed** (5 alternating runs, `-x 2000`):

  | Program | Baseline (s) | New (s) |
  |---|---|---|
  | GenMC ms-queue | 2.112 | 2.128 |
  | chase-lev | 1.868 | 1.872 |
  | linuxrwlocks | 1.840 | 1.826 |
  | test/hybrid/msqueue | 2.144 | 2.162 |
  | pipe/eventfd ping-pong, fd-heavy (`-x 300`) | 1.40 | 0.83 |

  The one exception is M3.

## Majors

### M1. Randomized execution: poll, select and epoll_wait use a kernel answer older than the word load, so correct programs get false deadlocks (new with this diff)

`poll_adjust` (epoll.cc) is handed `r` and `revents` from the real `poll(..., 0)` taken *before* `fdm_readable` runs. Then:
- `fdm_readable` runs `chan_load`, a model action: a scheduling point where other threads run.
- **Escaped, non-external channel:** `fdm_readable` returns -1, so the stale kernel answer stands.
- **Modelled channel:** the unseen-writer check `v == 0 && kernel_in && kernel_readable(fd)` runs only if the *stale* `kernel_in` was already set.

The result: the load reads the latest word (it already includes the other thread's write or close RMWs and `chan_kernel_changed`), the stale probe says "not ready", and `fd_wait` makes an AWAIT. `await_may_end` then finds the read mo-maximal and parks the thread for good, which is reported as "Deadlock detected".

The old code waited on the `chan_gen` futex, which did not lose these wake-ups. The blocking-read paths (`chan_wait_readable`, `fd_wait_kernel`) load first and ask the kernel second, so they are fine. Only the poll probe has the order backwards.

Reproducers (`C11TESTER='-x 100'`; baseline result first, new result second):

| Reproducer | Case | Baseline | New |
|---|---|---|---|
| `repro/m1-poll-escaped-close.c` | readv makes the pipe escaped; one thread closes the write end; main runs `poll(-1)` | 0/100 | 28/100 and 31/100 false deadlocks |
| `repro/m1b-poll-stdout.c` (POLL=1) | `dup2(p[1], 1)`; a thread does `fputs` and `fflush(stdout)`; main runs `poll(-1)` | 0/100 | **100/100** |
| `stdo2.c`, epoll_wait variant | same as m1b | 0/100 | 100/100 |
| `stdo2.c`, select variant | same as m1b | 0/100 | 100/100 |
| `repro/m1c-escape-matrix.c`, MODE=9 POLL=1 | vmsplice | 0 | 16 to 26/100 |
| `repro/m1c-escape-matrix.c`, MODE=7 POLL=1 | splice | 0 | 2/100 |
| `repro/m1c-escape-matrix.c`, MODE=2 POLL=1 | raw `syscall(SYS_write)` | 0 | 100/100 |

**Fix:** in randomized execution, after the loads, ask the kernel again for any fd the model does not decide: an escaped channel, or a modelled one whose word reads 0. Or reorder the probe to load first and poll second, as `fd_wait_kernel` does.

**A related degradation, worse than before:** a blocking read on a modelled pipe whose writer flushes stdio *after* the reader has parked (`stdo3.c`) gives 53/100 deadlocks in the baseline and 100/100 in the new lib. Writes the model does not see never write the word. Consider a bounded re-check of the kernel before an AWAIT on a channel can be reported as a deadlock. If not, document "stdio onto a modelled pipe" as unsupported.

### M2. A session's `random` from a cursor silently shares the kernel objects when no copy can be made: false deadlocks, and the cursor's own state is corrupted

`fdm_nest_mark` sets `nest_copy = false` whenever `fdm_window_refusal` would refuse. Examples: a socket made after the model started, a live peer, an untracked pipe.

Then `fdm_nest_child` does nothing, and the session's randomized runs forked from the cursor share W's pipe. Nothing refuses this and nothing warns. Afterwards W carries on as the cursor with the pipe already drained.

Reproducer: `repro/m2-session-socket.c` is window-fd-pipe.c plus a `socketpair` made before `pthread_create`. Run it with `repro/m2-session.txt` (`step 5; random 4; step 100`):
- The randomized execution gives `complete 1, buggy 3 (Deadlock detected)`.
- The continuation in W ends `buggy` too.
- Without the socket, both are clean.

The baseline behaves the same way (it shared every pipe), so the bug is old. But this diff claims that "each execution of a session's randomized execution from a cursor gets the same copies", and that claim fails silently in exactly the cases the refusal list names.

**Fix:** when `nest_copy` is false, make the session's randomized execution use the replay path (`window_fork_enabled()` false, re-run the cursor's script), or at least warn once.

### M3. Speed: a timed poll re-probes after every write by any thread (about 22% slower)

`random_timed_pause` sleeps with `retry_pause`, so any write by any thread ends the pause, and `fd_wait` then runs a full probe (a real poll plus a `chan_load` per fd) and `pickBool` again. The old code slept in 1 ms slices.

Reproducer: `repro/m3-timed-poll-spinner.c` with WRITES=1. Main runs `poll(pipe, 100 ms)`; another thread spins on a flag and does a `fetch_add` each iteration. With `-x 200`:
- baseline 9.49, 9.51 and 9.47 s;
- new 11.61, 11.61 and 11.69 s.

That is +22%, consistent across seeds; select is the same. Without the writes in the spin loop the two are equal.

**Fix:** wake the pause only on writes to the probed channel words (a deadline-bounded AWAIT on the block region), or keep the slice for writes to other locations.

## Minors (one line each)

- **m1.** `efd_copy`: a count of 2^63 or more (for example `0xfffffffffffffffe`) parses as a negative `int64_t` (`fdinfo_field`, which is also signed-overflow UB). The copy is skipped, the eventfd is shared, and the second window execution is pruned while the summary still says "exhaustive" (`repro/minor-efd-max.c`, `--window 5`: complete 1, pruned 1; replay gives complete 2). The warning also prints a stale errno ("Bad file descriptor").
- **m2.** On a copy failure (EMFILE near RLIMIT_NOFILE, no /proc, tee short) `nest_warn` warns once and then leaves the object shared or partly filled; the window still claims "exhaustive".
- **m3.** `fdm_window_refusal` skips fds 0 to 2 entirely: a socket or untracked FIFO that the program dup2's onto 0, 1 or 2 after the model starts is shared by window executions without a refusal.
- **m4.** `live_peer` treats a `/proc/PID/fd` it cannot read as "no peer". A same-user process that is non-dumpable, or one running setuid, that holds the pipe lets the window open.
- **m5.** `pipe_copy` puts W's bytes into fewer pipe buffers. A pipe that is full by buffer count but not by bytes in W (after splice or vmsplice) accepts a non-blocking write in the copy.
- **m6.** `chan_replace` keeps only `O_NONBLOCK` from the status flags (`O_APPEND` and `O_ASYNC` are lost; harmless for pipes today).
- **m7.** epoll_wait with maxevents smaller than the number of ready fds always returns the first ones in the interest list; Linux rotates through them. This is old behaviour, and randomized execution can starve a descriptor.

## Constraints (document; none of them is new)

- **Fds open at the run's snapshot are shared by every execution.** This includes fds the program opens before its first model call (a FIFO or socket opened at the top of main). They refuse no window.
  - `echo data | prog` (or `3< <(...)`) with a window that reads: window execution 1 reads `a`, execution 2 reads `b` (tested on fd 3). Plain randomized execution and `-g` behave the same, but a `-g` window over input that differs between executions is not sound.
  - Writing to an inherited stdout pipe goes out once per execution.
- **Randomized execution never times out a timed poll or select while another thread can still write.** It expires only when the virtual clock passes the deadline. The outcome "timed out before the write" is `-g`-only (as in the baseline).
- **Windows over a timed poll** (`winpoll.c`, window at step 7 or later) give 3 complete executions against `-g`'s 2. These are the documented granted-wait repeats: fork and replay agree, and the oracle counts them as redundant.
- **Raw `syscall(SYS_write)`, io_uring and stdio writes onto a modelled fd are unseen by the model.** See the M1 note on parking.
