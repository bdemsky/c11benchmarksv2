# Gate 36: finish=run (window finish)

Diff reviewed: wt-finish `window-finish` 613086c on next 77abe03 (`git diff 77abe03..window-finish`; commits 910e965,
46e4d23, 860c2fb, f17a3fe, 03c4b4a, 613086c), using the libmodel.so already built in wt-finish (`make -q` clean). The
base is lib-next (it is byte-identical to wt-next's libmodel.so at 77abe03). The plugin is lib-next/libCDSPass.so.

Scratch: `/tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate36/`
- `e1/order.c` and `e1py/falsegone.py` reproduce M1.
- `e6/pollA.c`, `e6/yj.c` and `e6/tw.c` reproduce M2.
- `e5/` holds the cost measurements (`loop.c`, `rloop.c`).
- `e4/det.py` and `e4/det2.py` are the determinism checks on msqueue-bug.
- `ident/one.sh`, `genmc/one.sh`, `fincmp/one.sh` and `cmp.sh` are the identity harnesses.
- `cc.sh` and `run.sh` are the build and run helpers.

**Verdict: two majors.**
- **M1:** the store's `map check` reports a finish bug that disappears as a verified `bug gone`, because the window
  is exhaustive, even though the finish is one schedule. An edit that only reorders thread creation "fixes" a bug
  that is still there.
- **M2:** a thread that polls with `sched_yield()` or a timed wait never wakes in the finish. -g's assume-blocked is
  never undone there, so the finish ends `blocked` and the end-of-main check never runs. Nothing is reported, and
  randomized execution finds the same assertion every run.

No false bug found. With finish off, behaviour is identical to next. Determinism holds.

## Suites (as the author claims)

| Run | Result |
|---|---|
| run.sh, CDSPASS=lib-next/libCDSPass.so, in 4 shards | **1378 passed, 0 failed** (391+302+341+344) |
| fork-replay.sh | 43 passed, 0 failed |
| window-scripts.sh | 9 passed, 0 failed |
| describe-sync.py, store-verdicts.py, scene-store.py | ok, ok, ok |

## 1. No change when the finish is off

- **regress:** every distinct EXPECT option line of every regress test except the 6 new finish tests, 851 runs per
  library. Each test was compiled once and run under lib-next and wt-finish. A fixed `--seed 7 --epoch` was added
  where a line had none. The comparison covers full output (session replies included) plus an md5 of every script
  written.
  - After normalizing build artefacts, everything is identical except:
    - libmodel paths, backtrace offsets and stack addresses;
    - `libmodel+0x6365e8` against `+0x639668` (the address of `tj_done` in libmodel) in session replies and script
      comments;
    - the `--keep-aslr --trace-hash` hash in seed-options.c, which includes that address;
    - pids, and one environment-dependent pipe warning that appears with neither library on a rerun;
    - `describe`, which has only the new `finish` key, as intended;
    - randomized execution scripts' `too-long` line, whose comment was reworded (see the minors).
- **GenMC corpus sample:** 52 programs (every 10th of `correct`, every 8th of `wrong`; 9 more did not compile with
  the shim). Each ran with `-g -M genmc`, `-g`, `-x 30 --seed 3`, `--window 4 --seed 3 --window-budget 200` and
  `--window 4 --seed 5 --window-budget 200 --trace-hash`. Output and scripts are identical after normalization; 2
  programs' `-g` runs hit the 60 s cap under both libraries.
- **Window group text and keys:** identical with finish off. The key gains `| finish X` only when a finish ran.
- **Window exploration with finish on:** every regress session test with a window (31 files) was run twice, the
  second time with ` finish=run` appended to each `window` line. Every `explore` reply has the same `executions`
  and `exhausted`. So the finish does not change -g's exploration of the window part.

## 2. Is the finish correct?

No false bug found.
- **Consistency:** the finish appends events after every window event; a frozen thread being delayed is always a
  legal schedule. The read candidates are already filtered for coherence (C11Tester's mo graph) and for RC11's SC
  rule (`scFeasible`), and `latest_index` picks the latest write among them. A write that turns out inconsistent
  prunes the execution (`FIN_PRUNED`), and that is never a bug.
- **Threads stopped mid-operation:**
  - `events=1..3` stops on an RMW-against-store program never split an RMW: no atomicity violation, no false
    assertion.
  - A waiter frozen inside `pthread_cond_wait` (`--prim=event`) and notified in the window completes in the finish.
    When the frozen waiter instead held the mutex, the window stalls and has no finish (by design).
  - Under `--prim=word` the window refuses mutex prefixes, so there is no word-mode finish of mutex code to test.
- **Weak CAS and spurious wake-ups:** the finish never fails a weak CAS or wakes a waiter spuriously. That is a legal
  subset of behaviours.
- **Deadlocks:** finish deadlocks (window-finish-dead.c) are real. The yield and timed-wait cases below end
  `blocked`, not as a false deadlock.

## 3. Exhaustiveness claims

The claim text is right: "exhaustive for … ; then (finish=run) … the finish is one schedule, not explored, and
exhaustiveness covers only the window part". But the JSON says `exhaustive: true`, and storage.py's verdicts do not
know about the finish. **M1.**

## 4. Determinism

- On msqueue-bug, window threads p1, p2 and consumer, budget 300, finish=run: fork mode and `--window-replay` give
  the same counts (300 executions, 163 buggy) and the same 144 outcome groups (same hash).
- `continue K` on a finish bug reaches the same bug with `diverged: false`.
- `explain w1-K` and `trace w1-K` repeat identically (only `ms` differs). Both show main's joins and the assertion
  in the finish, and the cause (a stale relaxed read in the window).
- In the store, `map check` before any edit says `same`.

## 5. Hangs and the bound

| Case | Finish outcome |
|---|---|
| Spin loop waiting for a frozen thread (AWAIT) | complete |
| `usleep` poll loop | complete |
| Join, then assert | complete |
| Counter loop (V=3) | too-long at 2009 actions (by design) |
| `sched_yield` or `pthread_cond_timedwait` poll loop | **blocked, check never runs (M2)** |

## Majors

### M1. `map check` says `bug gone` (verified) when only the finish's single schedule changed

The store (`storage.py` `_compare_groups` and `recheck`) treats a bug that vanished from an exhaustive window as
`changed: bug gone`. doc/session.md says "Only an exhaustive window's `changed: bug gone` is verified", and
agent-guide says "Only an exhaustive window says `bug gone` for certain". A finish=run window reports
`exhaustive: true` (`window_claim` returns true; `exploration: exhaustive`). A bug that lives only in the finish is
one unexplored schedule. Any edit that changes that schedule (thread creation order, an extra access, a loop count)
makes the bug vanish from the group list, and the store then calls it verified gone. The real program still has the
bug.

**Reproducer:** `e1/order.c`, driven by `e1py/falsegone.py`.
- Program:
  - w1 and w2 spin on `go` (seq_cst); then w1 stores `x=1`, and w2 sets `seen=1` if it reads `x==0`.
  - r stores `go=1`.
  - main creates w2, w1 and r, joins all three, then `assert(seen==0)`.
- Variant A creates w2 first, so w2 is structurally first and runs first in the finish: it reads 0, and the assertion
  fails in the finish.
- The "fix" swaps the two `pthread_create` lines, so w1 runs first in the finish and there is no bug. The real
  program still lets w2 run first.
- Steps: `run_until('r: at=order.c:19')`, `scene save go`, `window(threads=['r'], finish='run').explore()` (result
  saved, `buggy 1`, `exhaustive: true`), `map_check()` (`same`), then swap the lines, rebuild and `map_check()`.
- Result:

```
{"scene": "go", "line": "window threads=r finish=run", "status": "changed",
 "what": ["bug gone", "1 new outcome group", "1 outcome group gone"], ...
 "bugs": {"before": ["Abort (T1 in main after order.c:35)"], "now": []},
 "exhaustive": {"before": true, "now": true}}
```

The CLI shows the same: `--seed=N --window-at=order.c:19 --window-threads=r --window-finish` finds the assertion with
w2 created first, and says `window: exhaustive` with no bug when w1 is created first.

**Fix direction:** in `_compare_groups`, a gone bug whose saved group has `finish == 'buggy'` (or `bug_in`) must not
make `bug gone` verified. Say "finish bug not reproduced (the finish is one schedule: not verified)" and give it the
`bug_check` path that lost scenes get. Alternatively, do not report `exhaustive: true` for the bug set of a
finish=run window. Update doc/session.md and agent-guide.md to match.

### M2. `sched_yield` and timed-wait poll loops end the finish as `blocked`: the end-of-main check never runs

In -g, a `sched_yield()` loop (`timed_sleep_point`, TRUST_YIELD_REPEATS) and a `pthread_cond_timedwait` retry loop
(`TimedWait::trustTimeout`) mark the thread assume-blocked after a few retries, and a revisit later gives its read a
new value. The finish has no revisits, and `finish_wake` only wakes ATOMIC_AWAIT and mutex waiters. So once another
thread writes the polled flag, the poller is never woken. The finish ends with outcome `blocked` (counted as
complete, no bug), and main's final check never runs. doc/windows.md defines `blocked` only as "a condition
variable's waiter when main has returned", so nothing tells the user the check was skipped.

**Reproducer:** `e6/pollA.c`. main does `while (!atomic_load(&done)) sched_yield();` (V=2), joins, then
`assert(cnt == 12345)`, which always fails. The frozen setter stores `done=1` after `go`.

```
V=0 (empty spin) finish:  the bug is in the finish ... [BUG] ... pollA.c at line 32
V=1 (usleep)     finish:  the bug is in the finish ... [BUG] ... pollA.c at line 32
V=2 (sched_yield) finish: finish=run: 1 finish (complete 0, buggy 0, blocked 1, ...)   <- no bug
V=2 randomized execution (-x 3):       [BUG] ... pollA.c at line 32  (every execution)
```

- Options for the finish runs: `--seed=1 --window-at=pollA.c:14 --window-threads=w --window-finish`.
- The same happens when a non-main thread polls (`e6/yj.c`: the poller yields, main joins it, then `assert(0)`), and
  with a `pthread_cond_timedwait` poll loop (`e6/tw.c`). Both prims end `blocked`, and `assert(0)` is never reached.
- The trace (-v2) shows the poller read `done=0` five times. The setter then wrote 1, and the poller was never
  scheduled again.

**Fix direction:** in the finish, a write (or `finish_wake`) should clear the yield and timed-wait assume-blocked
state of threads whose last reads it could change, as randomized execution's `wake_up_sleeping_actions` does. At least, a finish
that ends with a thread blocked before main returned should say that the end checks did not run (a distinct outcome,
or a warning in the claim and the groups).

## Minors

- Randomized execution's `too-long` script comment was reworded (script.cc). With the finish off, randomized execution scripts are no longer
  byte-identical to next's; only the comment after `too-long N` differs.
- `window_finish_over` treats an explicit `-b` equal to the default (`lim == d.trustbound`) as unset, and uses 2000
  instead.
- In the finish, `scFeasible` can still call `noteCut` (when `curNew`). A finish read that only the S-cut refuses then
  increments `numCut` and turns the window's claim into "exhaustive modulo prefix-first order". That is conservative
  and triggered by finish events. Found by reading the code; not reproduced.
- The `blocked` definition in doc/windows.md is incomplete (see M2).
- `fin_taken` in session.cc is never reset. This is harmless: `win_fin_out` guards it.

## Constraints (no change requested)

- **C1, finish cost (TI-29).** A finish costs -g's per-action time, which with any SC event is far worse than
  linear. Measured on 2 frozen producers doing relaxed `fetch_add` in a loop, with a seq_cst `go` flag:

  | Finish actions | Time |
  |---|---|
  | ~250 | 0.14 s |
  | ~500 | 0.9 s |
  | ~1000 | 5.3–8.3 s |
  | 2000 (the default bound, cut off as too-long) | **92 s** |

  The same program with no seq_cst access takes 0.06 s for 2000 actions. So with the default bound, a finish that
  reaches the bound costs about 1.5 min per window execution, and default `atomic_load`/`atomic_store` are seq_cst.
  The bound also makes benchmark-style finishes too-long: 2 frozen producers × 1000 ops already exceed 2000 actions.
  That case is visible (`too long N`), not silent. Suggest a wall-clock bound, or a lower default when SC events
  exist.
- **C2.** With finish=run, `continue K` puts the cursor at the execution's end, so there is no mode switch back at
  the window end. `step` and `random` then fail with "the execution has ended here"; seen in session-twophase.c and
  session-path.c with finish added. This is documented, but agents must reopen the window without the finish to
  continue from a window end.
- **C3.** A window that stalls never runs a finish (a window thread waits for a frozen one, e.g. a frozen thread holds
  the mutex). End-of-main checks are then never reached; add the thread to `threads=`.
- **C4.** A counter-bounded spin (no AWAIT) runs to the bound and is reported too-long. This is by design.
- **C5, `--prim=word`.** No finish-specific problem. The lock wake in `finish_wake` and `wake_parked` applies only
  with `--prim=event`. In word mode, windows refuse mutex prefixes, so the finish only meets atomics and futex words.
  Nothing for step 13 beyond deleting the `prim_event_mode` conditions.
