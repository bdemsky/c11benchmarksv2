# Gate 6b review: runtime fixes (fix6-rt, b1b95f7..bfafcb2)

Reviewed: 65659e2 (forked child keeps its exit status, accurate assert message),
9fd91ce (a failed assertion ends the execution at once), bfafcb2 (a forked child runs atomics
and locks natively). Worktree /home/bdemsky/mc/benchmarks/wt-fix6-rt, base wt-next.
Scratch and reproducers: S=/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate6b
(`$S/b.sh` is the gate-6 b.sh with S pointing at gate6b).

**Counts: 0 major and 0 minor in the new code. One major that is older than this branch (wt-next
behaves the same or worse).**

Regression suite: `CDSPASS=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so test/regress/run.sh`
gives `regress: 468 passed, 0 failed` ($S/regress.out).

## Older than this branch

A. Major, both modes and both branches: a program that registers `pthread_atfork` handlers that take a
   lock (the usual "lock in prepare, unlock in parent and child" pattern) breaks the tool. The handlers
   also run when the model's own snapshot fork runs (snapshot.cc, `modellock`), which prints
   "Fork handler or dead thread trying to call into model checker...". The child-side handler also
   runs inside the real fork, before the wrapper sets `model_forked_child`.
   Repro: $S/af.c with V=0 (a thread and the child both take `m` and do an atomic add; the parent checks
   that the child exited 0). V=1 is the same program without `pthread_atfork`, and it is clean.
   - fix6-rt `-x 3`: "Fork handler ..." then `[BUG] Deadlock detected` (a false bug), and the run is
     killed at the timeout (exit=124). The program's child is left as an orphan in a futex wait.
   - wt-next `-x 3`: "Fork handler ...", no result, killed at the timeout, and an orphan is left.
   - `-g`: wt-next prints `Total executions: 0`. fix6-rt prints 1 complete and 2 blocked executions,
     after the "Fork handler" message.
   Outputs are in `$S/af0.wt-*.out` (the `.-x 3.out` and `.-g.out` files). I killed the orphans by pid.
   This is not caused by these commits. The fork wrapper already set `model_forked_child` after
   `real()` at b1b95f7, and the snapshot fork's handling of atfork handlers is older still.

## Checked, not findings

9fd91ce (an assertion ends the execution):
- -g, -G and randomized execution counts are unchanged with several assertions in three threads and main
  ($S/ma.c V=0,1). fix6-rt and wt-next give the same -g counts (1 complete, 1 buggy) and the same
  -G counts (V=0: 32 complete / 36 buggy; V=1: 24 / 31). GenMC also reports the violation. -G never
  takes the new branch, because `assert_bug` does not call `set_assert` under trustall and
  `park_after_bug` runs before `switch_thread(NULL)`. Under -g, `handleChosenThread` already ended
  the execution before `take_step` once `has_asserted()` was true, so no event is added or lost.
- Randomized execution assume ($S/as.c: `assume(r == 1); assert(r == 1);`): fix6-rt `-x 50` reports 0 buggy.
  **wt-next reports 26 of 50 buggy**, because the thread ran on past the failed assume. This commit
  fixes that false bug. -g is the same on both branches (1 complete, 1 blocked).
- The gate-6 A repro is now regression test assert-then-pipe-read.c, and it passes.

bfafcb2 / 65659e2 (forked child), each run in -x and -g, all clean (parent checks the child's
status):
- A child that only execs, or that spawns ($S/ex.c): fork+execlp (V=0), vfork+execlp (V=1),
  posix_spawnp+waitpid in the child (V=2), system (V=3), popen/pclose (V=4), and a grandchild doing an
  atomic add and then _exit (V=5). All keep the exit status 5.
- Many primitives in one child ($S/ch.cc): pthread_once, std::call_once, a C++ magic static,
  rwlock rd/rd/wr, std::shared_mutex, spinlock, a 1-thread barrier, condition_variable::wait_for
  (times out), notify, atomic::wait on a different value, sleep_for and usleep on the real clock,
  iostream and a 1000-entry std::map, 8-, 16- and 64-bit RMW, and CAS. The child exits 0 and prints
  its output.
- Timed waits on objects a parent thread held at the fork ($S/tl.c V=0..5): mutex_timedlock,
  sem_timedwait, rwlock_timedrdlock and timedwrlock, trylock+nanosleep, and a futex wait with a
  timeout. Each times out after about 50 ms with the right return value.
- fork from a worker thread while another thread runs; the child does 1000 lock/atomic rounds, then
  exit(), pthread_exit, or a return from the start routine ($S/fw.c V=0..2). The statuses are
  3 / 0 / 0, as natively.
- Parent and child talk through MAP_SHARED atomics; the child spins until the parent's flag is set
  ($S/sh.c). Clean.
- Interference with the parent's run: each execution forks a child that is never waited for. The
  child does 20000 rounds of lock, fetch_add and malloc/free, concurrently with the run's later
  executions ($S/st.c). The counts are identical with and without the fork: -g and -G give 36
  complete, 36 blocked, 18 pruned (GenMC gives 36 without the fork), and -x 300 is clean.
- Gate-6 fk1.c V=0,1,2 (a mutex, an atomic RMW, and printf+exit in the child): clean in -x 10 and
  -g (before: status 127 and a false bug).
- Code read: in the child, `thread_current()` comes from the scheduler, which is SNAPSHOTALLOC and
  so private. ModelAction is SNAPSHOTALLOC, so `delete act` is private. Futex wait queues now use
  snapshot memory. All atomic paths from the CDS pass carry their width. The unsized
  `model_rmwr_action_helper` is only used for pipe words, and a child never reaches those, because
  its fds have escaped and `modelled()` is false there.

## Triage (coordinator, 2026-12-10)
New code clean; merged fix6-rt into next (bc58677), regress 474/474, pushed. Pre-existing atfork
major confirmed by me (af.c V=0 -x 3: false "Deadlock detected", then hang, orphan child):
dispatched as fix8-atfork.
