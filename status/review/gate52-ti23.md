# Gate 52: TI-23 / TI-38 / TI-39, branch ti23 (272337c..ti23: 5efc425, c22b02c, 74753a4, merge f608c42)

Verdict: **pass, no majors.**
- TI-39: `trylock_random_stale` accepts exactly -g's chain candidates. Every illegal stale read
  I hand-wrote into a -g script (hb, CoRR in the same thread, CoRR through another thread) is
  refused, in randomized execution as in -g.
- TI-38: only changes the DUPLICATE diagnostic. Duplicates are still counted and reported as
  bugs.
- TI-23: the bound is -g only, and every cut is reported (INCOMPLETE line, LOSS_BOUND,
  "NOT verified exhaustive").
- The main cost is a design constraint, below: `-L 4` is on by default and counts failures
  per execution, not per loop. So terminating programs that were exhaustive before can now
  lose executions, and bugs, by default. They are flagged INCOMPLETE, never claimed
  exhaustive.

The base is lib-next/libmodel.so (= next 272337c). The library under test is
wt-ti23/libmodel.so (f608c42). The plugin is lib-next/libCDSPass.so. Reproducers are in
logs/gate52/.

## Runs
- test/regress/run.sh in full (2 shards): 896 + 847 = **1743 passed, 0 failed**.
- test/hybrid/fork-replay.sh: **56 passed, 0 failed**, 0 skipped.
- test/trust/window-scripts.sh: **53 passed, 0 failed**.
- window-oracle.py, default set: **204 windows, 0 failed**. With `--park`: **331 windows,
  0 failed**.
- window-oracle.py `--fork-replay` on 23 lock-heavy programs. These are the trylock, timedlock
  and spinlock regress tests, logs/ti36/re/* and re2/*, and my p2.c and p3.c below. Result:
  597 windows, 624 fork-vs-replay comparisons, 7125 window scripts identical. 61 failed, all
  in 4 programs, and none is a TI-39 regression:
  - **trylock-backoff-bound.cc, timedlock-retry-bound.c** (new tests): there are two kinds of
    failure.
    - "No exhaustive line": the window correctly says NOT verified exhaustive (-L cut).
    - "Extra" window executions: a window counts -L failures from the window's start, so it
      completes executions that -g cut (see constraint C2). Expected. The oracle cannot judge
      bounded programs.
  - **prim-event-replay.c** (a buggy program, so no exhaustive line) and
    **window-timed-retry.c** ("extra": the repeated-timeout rule counts from the window's
    start). Both fail the same way on the base library: 20 failed + 6 skipped there, against
    18 failed + 0 skipped here. The only differences are 2 base-only fork-vs-replay
    divergences, "2.4 is not a candidate", which is the TI-39 symptom. The branch fixes them.
- Deep oracle (`--fork-replay --cuts 30 --execs 40`) on p2.c, p3.c, trylock-stale-replay.c
  and mutex-noreinit.c: **956 windows, 0 failed, 0 skipped**; fork vs replay 956 compared, 7769 scripts identical.
- Identity against 272337c on 20 programs (8 lock/cond/rwlock regress tests, 6 other regress
  tests, 6 window-oracle programs):
  - `-g` counts: 20/20 SAME.
  - `--seed 7 -x 15 --trace-hash` (all execution hashes plus the summary, run twice per
    library): 40/40 SAME.

## TI-39: randomized execution follows a -g script's stale trylock. Sound; no major.
**What `trylock_random_stale` checks.** It only acts when the run follows a script whose steps
name reads-from (SCRIPT controller with `stepNamesRF`). Plain randomized execution and recording do not
change, as the identity hashes confirm. When it acts:
1. If the step names the chain end (`last_lock` if held, else the last unlock or init), it
   returns NULL. The trylock then behaves as in randomized execution.
2. Otherwise it walks back through action_trace over this mutex's lock, trylock and unlock
   actions:
   - Held writes (successful locks and trylocks) after the end are candidates.
   - The walk stops at the last chain write that happens before the trylock (or is in its
     thread). That write is itself a candidate if it is a held write.
   - A CoRR floor comes from the reads of failed trylocks that happen before it.
3. `quietRF` must find the named write among the candidates, or the step diverges as before.

This is `chainCandidates` restricted to held writes. One difference: -g's CoRR floor uses
every chain read (the TR lists), and randomized execution's uses only failed trylocks. The other chain
reads in randomized execution (lock read parts) belong to chain writes, which the hb stop already covers.
Wait releases are not in the walk, but a release that happens before the trylock implies its
acquirer's lock also does, so the stop is no earlier.

**Adversarial scripts.** I recorded -g scripts and edited one trylock step to name an illegal
held write:
- p1.c: t acquires flag f, which main stores release after `lock; unlock`. Then t calls
  `assert(trylock(m) == 0)`. Naming main's lock (before the hb unlock) **diverges:
  "1.3 is not a candidate (candidates: 1.4)"**. There is no false assertion.
- p2.c: the same thread's first trylock reads 1.6, and the second names the older 1.3 (CoRR):
  **diverges** in randomized execution and in -g.
- p3.c: thread a's failed trylock reads 1.6, then a releases f; b acquires f and its trylock
  names 1.4 (CoRR through hb): **diverges** in randomized execution and in -g.
- Legal stale scripts (p3 g4: two threads read 1.4 after 1.5 and 1.6) replay with the trace
  hash matching.

**adoptChain.**
- The kept rf is used only when it is a held write of the same mutex that is already in the
  graph (`giOfWrite >= 0`) and not the end. Otherwise it is reset to the end as before.
- Plain randomized execution's note is `last_lock`, which equals the end whenever the trylock fails, so
  nothing changes outside scripts.
- `-m` chain collection nulls `last_lock` and resets rf to init, so it is not kept.
- The adopted event is a chain read (chainR), as -g's own failed trylocks are. So the park
  rule's chain-end filtering (probes only) and maxKeptWrite see the same shape -g makes
  natively.
- The oracle runs over stale prefixes (p2, p3, trylock-stale-replay, mutex-noreinit,
  mutex-reinit) found no missing or extra window executions.

## TI-38: DUPLICATE hash without model-thread plain stores. No major.
- Duplicates are only counted and printed. `numDuplicate` feeds only the summary line, and
  compare.py / prim-compare.py read it. A flagged execution's status (BUGGY etc.) and its bug
  report do not change. A false DUPLICATE is a false optimality warning only; it never drops
  a bug.
- A store that is read in one graph and not the other: the reader's term hashes
  `eventHash(rf)`, so the graphs stay distinct as long as the two rf writes hash differently.
  There is one weakness, minor m1.

## TI-23: -L. No major; one design constraint.
- **-g only.** The check is `trust_mode() && !state.sem` in `mutex::try_lock`. Randomized execution and
  sem_trywait are not affected, and the random hashes are identical.
- **Counts.** There is no change on the 20 identity programs. The author's lcmp shows no
  change at -L 4 on the trylock/timedlock regress tests. But terminating programs can
  change; see C1.
- **Always reported.** A cut sets `cutoff`, so `endExecution` counts BLOCKED, increments
  `numLockCut` (summary line "... (-L N): k (INCOMPLETE)") and records `noteLoss(LOSS_BOUND)`.
  - So window claims (`cutSummary`) and session claims (`window_claim` uses `hasLoss`) say
    "NOT verified exhaustive" / "not exhaustive". The oracle output confirms this ("6 cut off
    by the event bound (the first: a trylock of one mutex failed more than -L 4 times...)").
  - A bug before or after the cut in another thread is still BUGGY and reported.
  - With `isCutOff`, a thread waiting for a mutex the cut thread holds is not reported as a
    deadlock (model.cc:1274). That is correct.
- **Scripts.** A blocked execution recorded with `-L 2` holds `options -L 2` and `cut-off`.
  - It replays with the hash matching under -g, under -g with `-L 4` (message "recorded with
    -L 2; the command line's 4 wins") and in randomized execution ("its options -L are for runs with -g;
    skipped").
  - Window and session option handling is shared with -T (SCRIPT_OPT, script_options).
- **sem_trywait and rwlock trylocks** are not under -L.
  - sem_trywait has its own repeated-failure rule (`tw.trustTimeout`).
  - pthread_rwlock_try*lock are model atomics: spin-assume, or the -b/10 loop bound, which is
    also INCOMPLETE.
  - The -L section does not say this (m4).
- **Error-checking self-relock**: `pthread_mutex_trylock` on an error-checking mutex the
  thread holds fails through `try_lock`, so it is counted. That is harmless: it can only
  fail, and spin-assume ends a side-effect-free loop first. Timed lock self-relock returns
  EDEADLK before the try, so it is not counted.

## Majors
None.

## Constraints
- **C1. The default `-L 4` is per execution, not per loop. Terminating code that was
  exhaustive before now loses executions, and bugs, by default.** It is reported
  (INCOMPLETE), never claimed exhaustive, but it breaks GenMC count parity on such programs.
  **The GenMC parity run should pass `-L 0`.**
  - Reproducer logs/gate52/p6.c: trylock-then-lock contention counting, no retry loop. Two
    threads each run 5 × `{ if (trylock(m)) lock(m); x++; unlock(m); }`.
    - `-g -L 0`: 34904 complete.
    - `-g` (default): 34872 complete + 32 cut (INCOMPLETE).
  - Reproducer logs/gate52/p4.c: 6 polling trylocks and `assert(fails < 6)`.
    - `-g -G -L 0`: 203 complete + 7 buggy.
    - Default: 185 complete + 17 cut, **0 buggy**: the bug is missed (reported INCOMPLETE).
    - `-L 5`: 203 complete, the 7 bug executions cut.
  - A per-mutex reset on success would not help: the scoped_lock back-off also locks the
    mutex it failed on.
  - Recommendation: keep the bound, but say plainly in genmc-mode.md 4.5 and `--help` that
    it counts every failure of the thread on that mutex in the execution, not one loop's.
    Name the "trylock, else lock" pattern.
- **C2. Windows count -L from the window's start**, as the repeated-timeout rule does. A
  window over a -g execution's prefix explores executions that -g cut, so window-oracle
  reports "extra" executions on -L-bounded programs (trylock-backoff-bound.cc,
  timedlock-retry-bound.c). These programs cannot be oracle-checked; the oracle lists should
  exclude them or pass -L 0 where the program terminates.

## Minors (batch for the final review)
- m1 (TI-38) Every model-thread NA write has idx -1, so `eventHash` is the same for all of
  them. A read's rf term cannot tell two such writes to the same location apart. Before,
  the writes' own terms sometimes did. Two graphs that differ only in which model-thread
  store of a location a read reads, where the newer store is materialized only in that
  graph, now hash equal: a false DUPLICATE. This is diagnostic only. The author's 239-program
  compare saw no new DUPLICATE lines.
- m2 (TI-23) The -L check in `mutex_timedlock` runs before `tw.expires`, so an execution the
  repeated-timeout rule would have blocked at that try is labelled as an -L cut (INCOMPLETE)
  instead. The graph is the same. logs/ti23/lcmp: timeout-loop-stop-flag.c at `-L 2` has the
  same 27/37 counts as `-L 0` but "16 cut off (INCOMPLETE)". Checking -L only when the try
  would time out would avoid the false INCOMPLETE.
- m3 (TI-23) Wording. The script's `cut-off` comment says "-g's bound (-b) cut the execution
  off here" for an -L cut (script.cc:2745). The LOSS_BOUND claim text says "cut off by the
  event bound (the first: a trylock ... -L 4 ...)".
- m4 (TI-23, doc) The -L section does not say that sem_trywait loops (repeated-failure rule)
  and rwlock try loops (spin-assume or -b/10) are outside -L, or that windows count from the
  window's start (C2).
- m5 (TI-39) Randomized execution's divergence message lists only the end as a candidate ("candidates:
  1.8"), while -g lists every chain candidate ("1.8 1.6"). It is cosmetic, but a user
  reading a random divergence cannot see the stale candidates.
