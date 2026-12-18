# Gate 14: hyb3-window (hybrid step 3, atomics-only windows)

Reviewed: `git diff 066b21f..hyb3-window` (190fc7c, 19bed40, 77fd1c8, b9fa87a) in
/home/bdemsky/mc/benchmarks/wt-hyb3, with the worktree's libmodel.so (built from HEAD)
and CDSPASS=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so.  Scratch:
/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate14/.

**Verdict:** 3 majors.  Two are narrow (mixed-size prefixes; a randomized execution lone-spinner
pattern).  One affects every window session (a randomized execution bug's script does not replay).
Apart from these, the window machinery held up under everything I threw at it.

## What was checked

* **Regression suite.** `test/regress/run.sh` in full: **717 passed, 0 failed**.  The dl-*,
  spin, livelock and lone-spinner files (54 lines) pass on both lib-next and the worktree.
* **Plain -g, `--window 0` and plain randomized execution against lib-next, over the GenMC corpus**
  (`ref/genmc/tests/{correct,wrong}`, 564 variants; 29 do not build with the shim; 60 s each):
  * -g: complete/blocked/buggy/pruned counts are identical on all 402 programs that finish.
    ATOMIC_AWAIT changes no count.
  * `--window 0` equals -g everywhere except uninit-barrier (minor 1).
  * Randomized execution (`--seed 5 -x 30 --record`): the step sequences and outcomes are identical on
    every program.  The only diffs are a pre-existing segfault address that moved
    (join-invalid-tid) and a pid in an OOM message (spin-2cas10, OOM in both).  Note: trace
    hashes differ between the two libmodel builds even on identical schedules (they hash
    libmodel addresses), so I compared scripts, not hashes.
* **Speed.** -g and randomized execution (`-x 3000`) on dq, buf_ring, treiber and spsc: within noise
  (for example buf_ring -g 26.2 s vs 25.4 s, dq 4.40 s vs 4.41 s).
* **Randomly executed-prefix oracle** (my own; foracle.py in the scratch dir).  A window from a
  *randomly executed* prefix (seed s, `--window N` / `--window-at` / `--window-end`) is compared with
  the -g complete executions that contain the prefix's reads-from.  0 failures on:
  * a release sequence plus a plain write read atomically;
  * CAS mixes (strong, weak with spurious failures, fetch_add chains);
  * seq_cst fences, IRIW-sc and Dekker-sc;
  * create, join, and a thread that finished in the prefix;
  * main past its return and main calling `exit` (`--window-end`);
  * sleeps in the prefix;
  * a window that opens in a later execution (`--window-at`);
  * the GenMC chase-lev, ms-queue, ttaslock, dq, spinlock and ticketlock tests;
  * my treiber, msq and seqlock programs.

  The author's window-oracle.py on 7 programs it was not tuned on: all ok except mixsize
  (major 1).  The only other mismatches are prefixes holding failed spin iterations
  (constraint 1).
* **Data structures with seeded bugs** (Treiber stack with a relaxed push CAS, MS queue
  with a relaxed link CAS, seqlock without the writer's release fence, SPSC ring with a
  relaxed tail store).  Correct versions: 0 bugs in every window.  Buggy versions: the bug
  is found in every window whose prefix leaves it reachable.  Where it was not found
  (treiber_bug at N≥15), both poppers had already finished in the prefix: there was
  nothing to find.
* **Matching on re-run randomly.** The trace hash at the cut covers each action's type, thread,
  location and value (what was read or written).  So a prefix that repeats by (thread,
  index, kind, rf) with a different value is caught.  The plain-memory contents are not
  hashed (same exposure as -g).  "DID NOT REPEAT" never fired in any of my runs.
* **Refusal completeness** (C++ test, primitive used before the window).  Refused:
  * std::mutex, recursive_mutex, timed_mutex and shared_mutex;
  * atomic::wait and atomic_flag::wait when they block (futex);
  * counting_semaphore, condition_variable_any and promise/future;
  * function-local statics, pthread_once, spin locks, sem_*, eventfd and pipe.

  Not refused, correctly: latch, barrier and atomic::wait that never blocked; these are
  atomics only, and the window results match -g.  Primitives only *initialized* in the
  prefix (mutex, spin, rwlock, barrier, cond) and used in the window give -g's counts.
* **Bug scripts.** 75 window-session bug scripts were replayed (4 programs plus mixbug,
  several seeds and cuts).  All 71 window-execution scripts replay to the same bug with a
  matching hash.  The 4 failures are all major 2.

## Majors

### M1. A mixed-size prefix gives windows a value no execution has: a false bug, and missed rf

Randomized execution's `check_access_width` (randomized execution only) handles a mixed-width access by:

* forgetting the overlapping writes;
* turning the contents into a seq-0 plain write of the *accessing* width
  (`convertLatestContents`).

adoptPrefix adopts that state as is, with no refusal.  In the window (-g, no width check):

* a 32-bit load reads the converted 16-bit write's value 1, which never existed in the
  32-bit word;
* the load cannot read t1's store or the initial 0, which -g can.

The window-oracle and my oracle both show the mismatch (expected {2.2, plain:0, 3.2}, got
{plain:1, 3.2}).

Reproducer (`progs/mixbug.c`):

```c
#include <stdatomic.h>
#include <pthread.h>
#include <stdint.h>
#include <assert.h>
uint32_t w;
void *t1(void *a) { __atomic_store_n(&w, 0x00010001u, __ATOMIC_RELAXED); return 0; }
void *t2(void *a) { __atomic_store_n((uint16_t *)&w, 0x5, __ATOMIC_RELAXED); return 0; }
void *t3(void *a) { uint32_t v = __atomic_load_n(&w, __ATOMIC_RELAXED); assert(v != 1); return 0; }
int main() { pthread_t a, b, c;
  pthread_create(&a, 0, t1, 0); pthread_create(&b, 0, t2, 0); pthread_create(&c, 0, t3, 0);
  pthread_join(a, 0); pthread_join(b, 0); pthread_join(c, 0); return 0; }
```

Results:

* `-g`: 3 complete, 0 buggy.
* `-x 2000`: 0 buggy.
* `--seed {1..5} --window 12`: `[BUG] assertion ... line 9` every time, and its window
  script replays the false bug.

Fix: refuse the window, through `model_prim_use("a mixed-width atomic access")`, when the
prefix took the mixed path of `check_access_width`.

### M2. A randomized execution's bug script, recorded in a window session, does not replay

`window_init` sets `genmc_events = true`, so randomized executions in a window session write
-g's thread-done words (`store release libmodel+... thread finish` steps).  The default
window recorder writes the script of *every* buggy execution and prints "(it repeats the
execution)".  That includes randomized executions before the window opens, or when it never
opens.  Such a script has no `window` line, so its replay runs with
`genmc_events = false`.  The thread-finish steps are missing and it diverges.

Reproducer (seqlock without the writer's release fence, `ds/seqlock.c -DBUG`;
the window step is past the end, so the window never opens):

```
C11TESTER='--seed 2 --window 30' ./seqlock_bug
  -> [BUG] assertion ... ; "execution 3's script (it repeats the execution): .../c11tester-window-3.scr"
C11TESTER='--replay c11tester-window-3.scr' ./seqlock_bug
  -> script ... diverged at step 18 (line 26): thread 2 is not runnable ... script failed; no bug
```

All 4 failing replays (seqlock_bug at N=30, seeds 2 and 3) are this case.

Fix options:

* mark such scripts, for example with an options or genmc-events line, so the replay sets
  `genmc_events`;
* or do not write the thread-done words before the window opens, and write them at
  adoption instead.

### M3. Plain randomized execution: a lone spinner that does a same-value successful CAS is no longer reported, and the run aborts (OOM)

`cds_spin_exit`'s lone-spinner check now compares `eff_writes` (GenMC's rule: a
successful CAS is always effective) instead of `thread_writes`.  `thread_writes` treated
an RMW that writes back the value it read as a look.  Reproducer (`spin/ls.c`, WHICH=1):

```c
atomic_int f, x;
int main() { while (!atomic_load(&f)) { int e = 0; atomic_compare_exchange_strong(&x, &e, 0); } return 0; }
```

Results with `C11TESTER='-x 2'`:

* lib-next: `[BUG] Deadlock detected (livelock: the only thread that can run spins without
  effect)`, in 0.04 s.
* worktree: after 10 s, `out of memory for the model's snapshotted heap ... run aborted`.

Other loops (exchange and fetch_add of the same value, failed CAS, sched_yield, the
regress lines) behave as before.  Fix: in randomized execution's check, also treat an RMW whose written
value equals the value read as no effect.  Keeping `eff_writes` unchanged for -g is fine.

## Minors (one line each)

1. `--window 0` is refused when main's first operation is a primitive: `model_prim_use`
   fires before step 0's pick, as in uninit-barrier, so a window at step 0 is not -g as
   doc/windows.md claims.  The same holds for a pending mutex op at step 0.
2. `--window-at FILE:LINE` never matches a line holding only thread ops (pthread_create
   and join positions are not source lines), so the window "never opened"; document this,
   or match them.
3. The refusal reason "thread N's read K reads from a write that is not in the prefix"
   (std::jthread setup, mixsize `--window-end`) is safe but cryptic; name the cause
   (a forgotten or mixed-width write).
4. `-W` counts the prefix's spurious CAS failures (`spuriousCount` sees the adopted `spurious`
   flag), so a prefix with ≥ `-W` failures silently disables spurious exploration in the window.
5. A window session costs about 15% more than -g at `--window 0` (dq: 4.37 s vs 3.78 s),
   from the always-on in-memory recorder and hashing.
6. `std::call_once` or `pthread_once` called by main before its first model action runs
   glibc's native once, so the hook does not fire.  This predates the branch and is
   harmless: the once word is plain memory that the window reads.
7. The window's `eff_writes` keeps counting after `-b` cuts off events (`curGi < 0`).  The
   old `nEff` did not.  This only matters in bounded executions.

## Constraints

1. **A prefix with failed spin or CAS-retry iterations has no -g counterpart** (design v3
   §7 step 3 (v)).  Complete window executions with such a prefix are real executions, but
   the oracle "complete window = complete -g with the prefix rf" does not apply (it
   expects 0).  Seen on:
   * spsc (29 of 36 cuts);
   * GenMC mpmc-queue (10 of 24);
   * GenMC treiber-stack (2 of 24).

   None gave a bug on a correct program.
2. With no fork snapshots, each window execution re-runs randomly the prefix; long prefixes
   multiply the cost (documented).
3. Trace hashes are not comparable across libmodel builds (they hash libmodel addresses):
   do not compare `expect-hash` across builds.
