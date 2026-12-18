# Gate 18: hyb7-await (hybrid step 7: AWAIT and tier-2 primitives)

Reviewed `git diff 8078ac8..hyb7-await` (d0d6d91, 03f5711, 868a62a, 581c5a9, 4b1cea9, 2674230) in
`/home/bdemsky/mc/benchmarks/wt-hyb7`.  The worktree's libmodel.so is up to date (`make -n`: nothing
to do).  Baseline: `lib-next/libmodel.so` (next 8078ac8).  Plugin: `lib-next/libCDSPass.so`.
Reproducers are in `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate18/`
(called `$G` below).

## Verdict

**One major (M1): `continue` diverges.**  In a session, `continue K` replays a window execution in
randomized execution.  If that execution contains a granted AWAIT, the replay can diverge, because randomized execution has
parked the thread.  This is new: before this diff, windows over these primitives were refused.

Otherwise the diff holds up:

* Randomized execution's parking is sound for every write the model's primitives make.  I found no false deadlock
  and no lost wake-up.
* The latest policy hides nothing a program can observe.
* Plain `-g` is unchanged on every program I tried.
* Randomized execution speed is within 3%; the primitives themselves got faster.
* The author's suites pass: regress 782/782, the window oracle, `--park` with and without
  `--fork-replay`, and window-scripts.

## Test results

* **Regress** (`test/regress/run.sh`, 4 shards, `CDSPASS=lib-next`): 182 + 200 + 214 + 186 =
  **782 passed, 0 failed**.
* **Window oracle:**
  * `window-oracle.py`: 150 windows, 0 failed.
  * `--park`: 96 windows, 0 failed.
  * `--park --fork-replay`: 96 windows, 0 failed; 179 fork-vs-replay comparisons and 904 window
    scripts identical.
  * `window-scripts.sh`: 5/5.
* **Bugs found in real code, randomized execution `-x200` and `-g`, old vs new.**  Every row gives the same
  result in both libraries and both modes.

  | program | result |
  |---|---|
  | once whose initialiser calls once (`$G/once-recursive.c`) | deadlock 200/200, and `-g` deadlock |
  | barrier(2) with 3 threads (`barrier-count.c`) | deadlock 200/200, and `-g` deadlock |
  | rwlock double unlock (`rwlock-dblunlock.c`) | "unlock ... does not hold" |
  | rdlock then wrlock in one thread (`rwlock-upgrade.c`) | deadlock |
  | readers writing under a read lock (`rwlock-rdwrite.c`) | race |
  | read before the barrier (`barrier-race.c`) | race |
  | a reader skips once (`once-race.c`) | race |
  | `std::call_once` that recurses (`cxx-call-once-rec.cc`) | deadlock 300/300 |
  | `std::barrier` short one arrival (`cxx-barrier-dl.cc`) | deadlock 300/300 |

* **Improvement: recursive function-local static** (`cxx-static-rec.cc`).
  * Baseline randomized execution: hangs for 60 s (the old `sched_yield` loop in the guard).
  * New: deadlock reported in 156 of 300 executions.
  * `-g`: the same in both.
* **No false deadlocks.**  `-x5000`, new library, 0 buggy on each of: rwlock-ok, barrier-ok,
  once-ok, cxx-shared-mutex, cxx-call-once, cxx-static, cxx-barrier, cxx-latch, barrier-small,
  condvar, sem.  Also `rwlock-many.c`: 14 threads, so the shared word 0 is used, with try, timed
  and blocking reads and writes; `-x1000` clean, 2.86 s against 3.63 s.
* **Plain `-g` counts are identical, old vs new:** rwlock-ok, rwlock-try, once-ok, barrier-small,
  condvar, sem, futex, tryjoin, cxx-shared-mutex, cxx-call-once(-rec), cxx-static(-rec), cxx-latch,
  cxx-sem, cxx-atomic-wait, and all the buggy programs above.
  * cxx-barrier and barrier-ok time out at 120-200 s in both libraries.
  * `prim_wait` was static to pthread.cc and served only barrier, rwlock and once.  Semaphores,
    futex, `std::latch`, `std::barrier`, `std::counting_semaphore` and `atomic::wait` never used it
    (they go through sysfutex.cc).
* **Speed** (7 runs each, alternating old and new, median; other agents were using the machine):

  | run | old (s) | new (s) | change |
  |---|---|---|---|
  | linuxrwlocks `-x2000` | 2.336 | 2.369 | +1.4% |
  | ms-queue `-x2000` | 4.490 | 4.458 | -0.7% |
  | mcs-lock `-x2000` | 3.210 | 3.193 | -0.5% |
  | barrier (cdschecker) `-x2000` | 2.649 | 2.670 | +0.8% |
  | join-chain (40 threads) `-x500` | 1.416 | 1.431 | +1.1% |
  | tryjoin `-x3000` | 3.225 | 3.301 | +2.3% |
  | once-ok `-x2000` | 2.079 | 2.107 | +1.3% |
  | cxx-static `-x2000` | 2.203 | 2.218 | +0.7% |
  | rwlock-ok `-x2000` | 2.494 | 2.196 | -12% |
  | cxx-shared-mutex `-x2000` | 2.642 | 2.354 | -11% |
  | barrier-ok `-x2000` | 2.405 | 2.281 | -5% |
  | barrier-many (32 threads × 5 rounds) `-x300` | 2.067 | 1.580 | -24% |

  * Every arrival at a barrier now wakes all parked threads, which re-read and park again.  That is
    O(N²) actions per round, where the old futex woke them once per round, yet it is still faster
    at 32 threads.
  * No new hangs.

## Majors

### M1. `continue` into a window execution with a granted AWAIT diverges

**What happens.**  A session's `continue K` drops the script's `window` line and replays the whole
window execution in randomized execution (`set_cursor`: `s->window = -1`).  Under `-g`, an AWAIT is granted in two
cases:

* a thread is parked when the window opens (`open_window2`);
* the new in-window grant (cds_await, 4b1cea9).

The granted AWAIT is then executed and recorded as a step (`2 @2.5 # await`).  During the randomized execution
replay, nothing has been written to the thread's watched word since its read, so `await_may_end`
returns false and the thread is parked (asleep).  The next scripted step is that thread's await, so
the replay diverges: "thread 2 is not runnable".  The cursor does not land at the window
execution's end, which is what `continue` exists to do.

**Coverage.**  `test/regress/session-park.c` passes only because there `main`'s arrival (a write to
the word) comes before thread 2's await in the window order.

**When it triggers.**  Whenever the granted thread's await is ordered before any write to the
location it watches.  An example is a waiter whose only other parties are threads that have not
arrived yet, while `main` just joins.  This is new with this diff: before it, a window over a barrier,
rwlock, once or guard was refused.

**Reproducer:** `$G/m1-bj.c` (barrier(2); threads 2 and 3 wait; main joins both) with the session
`$G/m1-session`:

```
pick 1;1;1;1;1
pick 2;2;2;2          # thread 2 parks in pthread_barrier_wait
window
explore               # ran=4 complete=1 blocked=1 pruned=2
continue 1
continue 2
```

Run it as `LD_LIBRARY_PATH=wt-hyb7 C11TESTER="--session-file=m1-session --session-dir=sd" ./m1-bj.exe`.
Both continues report the following:

```
{"cmd":"continue",...,"from_execution":1,...,"diverged":true,"warning":"diverged at step 10 (line 21): thread 2 is not runnable (runnable: 3)"}
{"cmd":"continue",...,"from_execution":2,"diverged":true,...}
```

By contrast, `--replay sd/w1-2.scr`, which keeps the `window 9` line and opens the window again,
replays fine, with a matching trace hash.

**Fix direction.**  A scripted `await` step means the wait ended.  Two options:

* When a script being followed names an AWAIT, enable it (treat it as granted) in randomized execution's
  `check_action_enabled`.
* Have `continue` keep the window position, so that the randomized execution replay grants at that step as
  `open_window2` does, and does what the in-window grant does.

Add a session regress where the parked thread's await is the first step of the window (m1-bj.c).

## Minors

* **m1. The in-window grant repeats executions (4b1cea9).**  Reproducer: `$G/m2-tryrd.c` with
  `$G/m2-prefix.scr`, `--replay m2-prefix.scr --window 6`.  The prefix ends after the tryrdlock's
  CAS read of its own word (WRITER); the window then makes its first-word load.
  * There are 7 complete window executions but only 2 distinct ones once the failed iteration is
    removed (EBUSY, and success).
  * Every rf choice of the in-window load that leads to the await (1.3, 1.17, 1.29, plain:0) gives
    a granted re-iteration with the same completions.
  * Nothing is lost and nothing beyond `-g` is added (checked by hand).  But the counts and bug
    reports are multiplied.
* **m2. The `--park` oracle mis-states multi-read iterations.**  It removes the failed iteration only
  from the read whose rf it dropped.  For `pthread_rwlock_tryrdlock` (CAS on its own word, then a
  load of the first word), the earlier read stays, so `$G/mix/tryrd.c` gives 11 false FAILs ("window
  2 complete vs 1 expected").  The shipped park programs have one-read iterations, so they miss
  this.  Also, `WAIT_SITES` `pthread_rwlock_` matches try-locks.
* **m3. A non-atomic write never wakes a parked thread** (`wr` excludes NONATOMIC_WRITE; a plain
  store makes no action at all until it is converted).  This only matters when user code writes a
  primitive word plainly while a thread waits on it, such as `once = PTHREAD_ONCE_INIT` or memset of
  a barrier.  That is a race (it is reported), and the baseline's futex `prim_wait` was not woken
  either.
* **m4. `await_may_end` looks only at each thread's last write to the location.**  It skips that
  write if it is NONATOMIC.  An atomic write after the read followed by a converted plain write in
  the same thread would be missed (same class as m3).
* **m5. `Thread::cid` is not used by adoption.**  `adoptPrefix` still sets ctid := runtime id
  (trust.cc:2529).  Design §3.7 says ctid := cid.  Today cid == runtime id in every randomized execution
  execution, because sessions replay continues in randomized execution, so tj_done indices agree.  The
  `next_cid` allocator only matters for an in-process window → randomized execution switch, which nothing does yet.
* **m6. With `nloc < 0`, every write re-scans the trace.**  When the watch list overflows or is
  empty, any write wakes the thread without a grant, and `await_may_end` re-walks `action_trace`
  back to `block_start`.  That is quadratic for a long park.  It is unreachable from today's
  primitives (at most 3 locations per iteration).
* **m7. Pre-existing, not from this diff: a rare false deadlock with `std::counting_semaphore` in
  randomized execution.**  Reproducer: `$G/cxx-sem.cc`, script `$G/sem.scr`; the baseline replays it to the same
  deadlock.  Thread 4 keeps reading the counter stale (0) after two releases, then waits in the
  futex for a notify that already happened.  1 in 3000 executions.
* **m8. Pre-existing: `-g` reports a deadlock for a correct `std::latch` program**
  (`$G/cxx-latch.cc`; 1 complete, 1 blocked, 1 buggy).  Old and new are identical, and randomized execution is
  clean.
* **m9. Pre-existing: an rwlock unlocked by a thread that does not hold it is not reported** when
  another thread holds the write lock (`$G/rwlock-foreign-unlock.c`).  The holder's WRITER on the
  unlocker's word reads as "my own write lock".  Same in old and new.

## Constraints and notes (checked, no action)

* **Parking soundness, case by case.**
  * Writes by an RMW wake the thread (`is_write` includes ATOMIC_RMW; the wake runs on the RMW's
    write part).
  * `pthread_barrier_init` and `pthread_rwlock_init` write with model atomics in randomized execution, so they
    wake the thread.
  * A write between the read and the park is caught: either by the seq check against
    `obj_wr_thrd_map`, or because the thread is still enabled when the write wakes others and is
    re-checked in `getNextThread`.
  * A park between an RMW's two parts is woken by the write part.
  * Windows wake and grant every AWAIT in `open_window2` before the fork.  The `--fork-replay`
    oracle agrees.
* **More than 4 watched locations cannot happen in randomized execution.**  Only `prim_await` (pthread.cc) emits
  an AWAIT in randomized execution; the other `cds_await` callers are trust-only, and each primitive iteration
  reads at most 3 words.
* **The latest policy hides nothing observable.**
  * Every primitive's first read is an RMW (barrier fetch_add, once and guard CAS) or was an RMW in
    the baseline (rwlock exchange and `fetch_add(0)`).  The waits' loads are bounded below by
    coherence.
  * The fast-path loads (once's first load, the guard's byte 0) stay outside `PrimLatest`, so
    stale fast-path reads are still explored.
  * The rwlock try-lock outcomes reachable at `-x2000` are the same 7 in both libraries.  Only the
    frequencies differ.
* **`genmc_events` is set only by windows, sessions and `-g` scripts**, so plain randomized execution does not pay
  for the tj_done stores.  The tryjoin path in those runs is one latest load.
