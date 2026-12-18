# Tracy server (tracy-capture): stack smash triage

Branch `triage-tracy` in worktree `/home/bdemsky/mc/benchmarks/wt-tracy` (based on genmc-mode
f34cfe5), not merged:

* `327b4a6` Forced wakeup of a sleeping condvar waiter must leave the waiter list (the fix)
* `ba4b76d` parse_options: call libc's getopt_long, not the program's (needed to pass `-x`)

Scripts: `scripts/tracy/triage/` — `run.sh` (one throwaway container per run, own netns and
`/tmp`, so up to 8 run in parallel; `LIB=`, `WAIT=1`), `gdbrun.sh` + `drive.py` + `post.gdb`
(runs tracy-capture under gdb, follows every forked execution and stops at the first
SIGABRT/SIGSEGV). Logs are in the same directory.

## Root cause

A C11Tester scheduler bug. It is not a stack-size or signal-stack problem, and Tracy is not at fault.

1. `Scheduler::select_next_thread()`: when no thread is enabled, it wakes a thread from the
   sleep set (`remove_sleep` + `set_wakeup_state(true)`). Such a thread is typically in a
   timed `pthread_cond_*wait` (Tracy uses `wait_for` → ATOMIC_TIMEDWAIT → sleep set). The
   regular path (`wake_up_sleeping_actions`) also removes the wait action from
   `condvar_waiters_map`. This path did not, so a **stale waiter entry** stayed on the
   condvar.
2. The thread runs on, finishes and is freed in `getNextThread` → `freeResources()`. That
   unlocks `mutex2`, the real pthread resumes its saved context, runs glibc's
   `start_thread` exit path (`__libc_thread_freeres`, arena/tcache shutdown) **on that
   thread's stack**, and is joined.
3. A later `notify_one` on that condvar: `RandomScheduler::selectNotify` picks the stale entry.
   `ATOMIC_NOTIFY_ONE/ALL` only skipped `state == THREAD_COMPLETED`, and the thread is
   `THREAD_FREED`, so `scheduler->wake()` sets it to READY. `is_complete()` is now false
   and the thread has no pending action, so `getNextThread` schedules it.
   `Thread::swap` resumes the dead context, whose `switch_thread` frame was overwritten in
   step 2. `__stack_chk_fail` follows.

## Evidence

* gdb (`gdbrun.sh`, 6/6 runs crashed after 128–1086 executions): the abort is on the
  process's main kernel thread. `fs_base` and `rsp` are inside a pthread stack block, and that
  pthread no longer exists among the LWPs. The overwritten frame holds libc return addresses
  (start_thread's frame with the stack base and size 0x801000), `&arena->malloc_state`
  (`0x…c8000030`) and a pointer into that thread's arena (`0x…c8000b78`, the garbage "return
  address" in every report, also in the original `out/abortbt-*.bt`). So glibc's thread-exit
  code had run on that stack.
* A temporary trace ring buffer in threads.cc (removed again; copy in the session scratchpad)
  shows the exact sequence in the crashing execution:
  `tlsdestructor finish T3; swap T3->T2; free T3; [real tid] helper wake T3; tlsdestructor
  returned (real thread); joined T3 r=0; swap T2->T3; <stack smashing>`. The model switches
  to a thread it has already freed. The only path that can make a FREED thread runnable is
  the notify wake described above.

## Fix (327b4a6)

* The waiter-list removal (and ETIMEDOUT for timed waits) moves from
  `wake_up_sleeping_actions` into `ModelExecution::remove_condvar_waiter(Thread*)`, and
  `select_next_thread` calls it for forced wakeups too.
* NOTIFY_ONE/ALL never wake or mark a completed/freed thread (`is_complete()`), as a guard.

## Results (wt-tracy libmodel, `run.sh 3000`, client `test_small_i10.native`)

| lib | runs × executions | stack smash | full captures | m_netWriteCnt / NetBuffer races |
|---|---|---|---|---|
| before (f34cfe5 + getopt fix) | 6 runs; 8433 executions printed | 5 of 6 runs aborted (after 1–2267 executions) | 195 | 8+8+3 reports at :2668/:2670/:2855, 6+3 in NetBuffer vector |
| after (327b4a6) | 7 × 3000 = **21000**, all complete | **0** | 606 | **0** |

(An 8th run did not start, probably a container name clash.) About 17 s per 1000 executions
now (most executions still take the "client already connected" path, see below).

## m_netWriteCnt race reports

These came from the same bug. They were false positives. A stale waiter entry can also
belong to a thread that is still alive. `notify_one` then picks that thread instead of the
real waiter, which loses the notification (spurious deadlocks), and sets the thread's
`wakeup_state`. The next time that thread stashes an action, `handleChosenThread`'s
`just_woken_up` branch **discards it unexecuted** (`set_pending(NULL)`). When that action is
a `pthread_mutex_lock` (m_netWriteLock / m_netReadLock), the thread enters the critical
section without the model lock, with no hb edge, and the counter accesses at
TracyWorker.cpp:2668/2670 vs :2855 are reported. After the fix there are 0 such reports in
21000 executions. The remaining ~2000 race reports are the main-thread vs. Exec-thread
relaxed `m_connected` pattern already described in tracy.md.

## Side findings

* **getopt interposition** (ba4b76d): tracy-capture links Tracy's POSIX `getopt/getopt.c` and
  exports `getopt`, `getopt_long` and `optind`. libmodel's `getopt_long` call binds to it.
  The current main tree resets `optind = 0`, and that port then returns -1 immediately, so
  every `C11TESTER` option is ignored (always 10 executions; the old pad1..pad5 workaround
  no longer helps). The fix resolves libc's `getopt_long` with `dlsym(RTLD_NEXT)`.
  `scripts/tracy/run_capture.sh` with the shared library is therefore stuck at -x10.
* Running fewer than ~1000 executions hides the bug now. The current main tree makes
  executions end at main's exit, so most executions are short "already connected" ones and
  only about 3% are full captures. The crash needs a full capture (timed condvar waits in
  Worker) followed by a notify.
* Not triaged: `[BUG] Deadlock detected` in ~31% of printed executions, both before and after
  the fix, mostly in "client already connected" executions.
* `ptrace` attach does not work in the container ("Inappropriate ioctl for device", even as
  the same uid), so run the process under gdb (`gdbrun.sh`).
* The coordinator's later rebuild of the shared libmodel.so (free() drops histories) was not
  used. All results above are from the worktree build.

## Merged and confirmed (2026-12-09)

The fix went in as 4f58438 (and getopt as 93bbe49). I rebuilt everything with the shared libmodel at
e142e53 and the new CDSPass, then ran `scripts/tracy/run_capture.sh 3000` × 4 with no padding:
12000 executions, 0 stack smashes, 0 `m_netWriteCnt`/NetBuffer races. Details are in status/tracy.md,
"Rerun 2026-12-09".
