# Gate 9: -W as a per-execution weak-CAS budget (606c02e, branch fix9-wbudget)

Reviewed: `git diff 0a8b59a 606c02e` in /home/bdemsky/mc/benchmarks/wt-fix9-wbudget
(trust.cc/h, execution.cc, randomsched.cc/h, threads-model.h, main.cc, params.h,
doc/genmc-mode.md §4.6, five regress tests).
Build: the worktree's libmodel.so (up to date, `make` had nothing to do) and the
lib-next libCDSPass.so. Parent build for comparison: `git archive 0a8b59a` into
the scratch directory.
Scratch directory: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate9/

## Verdict

**No major findings.** I found no wrong verdict, no wrong -g count, no crash and no randomized execution
regression. There is one constraint (a documented behavior change, but the doc understates it)
and one minor performance note.

## What was checked

### -g: is the budget sound and complete?

**Reasoning, checked against the code:**

- `spuriousCount()` counts `TEvent::spurious` over `top()->graph`.
- Every work item kind restores its count with its graph:
  - `applyReadAlt` cuts to `rstamp` and clears only the read's own flag. That read was not
    spurious when the READALT was pushed, because READALTs are pushed only for new reads.
  - `applyWeakFail` cuts to `cutstamp`, the last stamp at push time, so it restores the whole
    graph plus the one new failure.
  - `applyBackRev` keeps every event with stamp <= `rstamp` and every event in the write's
    view. `maximalExtension` refuses a revisit that would delete a spurious read, and it also
    refuses to revisit a spurious read itself: for `e == rgi` it does not `continue`, so it
    reaches the `ev.spurious` check.
- So on the path from the root to any execution E, no step deletes a spurious failure.
  Every `maybePushWeakFail` on that path therefore sees a count no larger than E's, and an
  in-budget E is never refused.
- At the frontier read inside a revisit frame, the graph can hold view events with larger
  stamps. They are in porf(W), so they are not po-after R and they stay in E. Counting them
  is correct.
- Blocked, assume and pruned executions only add items under a prefix that holds the same
  failures, so they do not break monotonicity.
- Refusing a push can only drop a subtree whose executions are all over budget. It cannot
  create duplicates.

**Empirical oracle.** For each program I ran `-g -W M -v2`, counted the "(fails spuriously)"
lines in each complete graph, and checked that the number of graphs with <= N failures equals
the `-g -W N` count for every N <= M. All matched, with no duplicates and no lost replays.
`oracle.sh` is the script.

| program | what it covers | -W 0..M counts (all equal to the oracle) |
|---|---|---|
| p1.c | 3 threads, loop-free weak CASes, rf-dependent expected value | 18 / 61 / 99 / 115 / 119 |
| p2.c | 3 threads, acq_rel weak CASes, branches on CAS result, revisits | 18 / 52 / 79 / 90 / 92 (/92) |
| p3.c | 3 threads, weak-CAS counter retry loops + message passing | 96 / 528 / 1752 / 4524 |
| p4.c | weak-CAS spinlock (pass-marked loop, blocked executions) | 6 / 6 / 6 / 6 complete |
| p5.c | `__VERIFIER_assume`, branch on load, CAS chains | 12 / 41 / 66 / 75 / 76 |
| p7.cc | C++ Treiber push+pop, 2 threads | 40 / 256 / 962 / 2762 |
| tr2.cc | gate-7 C++ Treiber stack, 3 threads | 320 / 2848 / 14256 (matches the doc) |

The oracle checks that the counts are consistent across budgets, but it relies on the same
monotonicity argument, so it is not independent. I also counted three small revisit-heavy
programs by hand, and all matched:

- **h1.c:** T1 `CW(x,0,1)`; T2 `r=load(x); CW(y,0,r)`.
  - Expected 2 / 5 / 6 / 6 for -W 0..3. Got 2 / 5 / 6 / 6.
- **h2.c:** like h1, but T2's CAS does not depend on r.
  - This hits the backward revisit that deletes a (non-spurious) weak CAS.
  - Expected 2 / 5 / 6 / 6. Got the same.
- **h3.c:** T1 `if (!CW(x,0,1)) store(z,1)`; T2 `load(z); CW(y,0,1)`.
  - The revisiting write depends on a spurious failure.
  - Expected 1 / 4 / 6 / 6. Got the same.

### Randomized execution state (`RandomScheduler::weakCasFailed`)

- It gives the same policy and the same RNG use as before: an early return happens before
  `random()`, just as the old `&&` short-circuit did.
- `RandomScheduler` is SNAPSHOTALLOC and its `SnapVector` is snapshot memory, so rollback resets it.
- Thread ids are never reused within an execution (`next_thread_id++`), so a new thread starts
  with no state.
- Forked children inherit a copy of the process state, the same as for the old `Thread` field.
- **f1.c test** (`-x 200 -w 1`), on both the new build and the parent:
  - Each thread's first retry loop takes exactly 2 attempts.
  - The next loop again takes exactly 2.
  - Main's first CAS in each execution fails, even though the previous execution ended on a
    spurious failure, which shows the state is reset per execution.
  - Result: 200/200 executions bug-free.

### -g/randomized execution split

- `set_cas_spurious(random scheduler->weakCasShouldFail())` runs only when `!trust`.
- In -g, `beginAction` sets the flag from the graph.
- `weakCasDone` and `Thread::cas_spurious` run in both modes. That is harmless: there is no
  in-situ mode switch in this tree, since `trust` is created once in model.cc.
- `cmodelint.cc` still reads `Thread::cas_spurious` for the result.

### Regression suite

The full `test/regress/run.sh` (CDSPASS=lib-next, TMO=120) gave **543 passed, 0 failed**.
This includes the five changed or new weak-CAS tests and the fork tests.

## Findings

### C1 (constraint): default -W 1 no longer finds two-failure bugs that span threads or call sites

The parent's -W 1 gave every call site its own spurious failure. The new -W 1 allows one per
execution. So a bug that needs two independent weak CASes to fail is now missed at the default,
for example two threads that each fail one try-claim.

**Reproducer:** `c1.c` in the scratch directory. Each thread tries `CW(&slot[i],0,1)` once, and
on failure runs `assert(fetch_add(&fails,1)==0)`.

| build | -g | -g -W 2 |
|---|---|---|
| parent (0a8b59a) | buggy 1 | buggy 1 |
| 606c02e | **buggy 0** | buggy 1 |

The change is intended (it is the point of the budget), and the doc does say "a bug that needs
more spurious failures in one execution than -W allows is missed". But its only example is the
same-site two-attempt trylock. Suggestion: also mention that failures in different threads now
share the budget, since that is the case users will not expect. Randomized execution (`-w`) can still find
c1, because its never-twice-in-a-row limit is per thread.

### M1 (minor, performance): `spuriousCount()` scans the whole graph on every push attempt

It is O(|graph|) per weak-CAS read that reads the expected value, even once the budget is
spent; it is skipped only when `lim <= 0`. I measured it with `perf2.c` (one thread, 1000
Treiber pushes, -W 1, 1001 executions):

- Baseline: 4.69 s.
- With four extra `spuriousCount()` calls per push: 5.76 s.
- So the scan costs about 6% of runtime per call.

That is negligible today. On long executions (graphs up to the default bound of 100000
events) with many weak CASes it grows quadratically per execution. A running counter kept in
`TFrame`, adjusted in `apply*`/`cutTo`, would make it O(1), but the graph-derived count is
simpler to reason about. This does not block the gate.

### Notes (not findings)

- Pass-marked weak-CAS spin loops (perf3.c, p4.c) explore spurious failures as blocked
  executions. This is the same in the parent and is unchanged by this commit.
- The test counts in the diff check out: weak-cas-lone-retry 4 / 10 / 20, retry-bound
  14 / 32 / 60, two 4 / 5 / 2, budget 4648 / 496, trylock2. All pass, and the lone-retry
  formulas C(3+k, k) are right.

## Triage (lead, 2026-12-10)
- No majors. Merged into next as 9bf7108; lib-next libmodel updated.
- C1: accepted as a constraint (the budget is by design, per the user). Doc note added in 3712bdc.
- M1: batched minor. Fix: a running count kept in the graph, restored along with it.
- Found while updating: lib-next/include had been stale since the round-5 merges (cmodelint.h, mutex.h, condition_variable). Synced it. Bring-up builds compiled against the old headers since 2026-12-09 22:01 should be rebuilt.
