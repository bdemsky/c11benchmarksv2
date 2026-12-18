# Gate 7 review: spurious weak-CAS failure (fix7-wcas, fix7-wcas-pass)

Reviewed: runtime `06cab97..fix7-wcas` (4d8214e, 604dab8, af5aca3) in
wt-fix7-wcas, and pass d4d0ad8 in wt-fix7-wcas-pass (build/libCDSPass.so).
Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate7/

**Result: 0 major, 1 minor (a design limit), 1 pre-existing crash outside this change.**

## What was run

- `test/regress/run.sh` with the new plugin: **453 passed, 0 failed**. The
  weak-cas-* and cas-* subset: 33/33.
- **Independent -g oracle on random programs** (`gate7/rand/random.py`,
  `gen2.py`). Each program is loop-free, with 2-3 threads, 1-2 locations,
  and a mix of stores, loads, FAIs, and strong and weak CASes with random
  success/failure orders. Some CASes have success-dependent stores and
  `if (!ok) assert(load(..) != v)`. For k weak CASes, GenMC runs on all 2^k
  variants. In each variant every weak CAS is either strong or
  `r = load(failure order); assume(r == expected); ok = 0`. The oracle is the
  union of the GenMC rf+CAS-success classes over those variants (and for the
  verdict: bug iff some variant has a bug). This avoids GenMC v0.20's
  lost-execution issue.
  - random.py (counts): **343/343 programs match exactly**, with no
    duplicates. The largest had 7696 executions.
  - gen2.py (counts plus assert verdicts): **258/258 match**, 78 of them
    buggy.
  - Together these cover backward revisits that delete, keep or change weak
    CASes, success-dependent continuations, and mixed failure orders. I found
    no inconsistent, duplicate or lost execution.
- **Failure order** (`t/fo1.c`). A weak CAS (acq_rel success) on
  `flag` reads the release store of flag=1 and fails spuriously; the thread
  then asserts `data == 1`.
  - Relaxed failure order: -g reports the assertion (2 complete executions,
    1 buggy), and so does randomized execution. This is correct under RC11, because the
    failed CAS is a relaxed load.
  - Acquire failure order: 3 executions, no bug, in both -g and randomized execution.
  - GenMC v0.20 reports no bug in either case: it apparently does not apply
    the failure order to a spurious failure. This is a GenMC issue, not ours.
- **Spin loops and -g** (`t/lone.c`, a weak-CAS spinlock).
  - NT=2/ITER=3: 20 complete executions with -g, -g -W 0 and -g -W 2. The
    same program with strong CASes also gives 20. Only the number of blocked
    executions grows.
  - NT=3/ITER=2: 90 complete in both cases. No false deadlock.
  - NT=1/ITER=50: 1 complete and 50 blocked, with no deadlock reported.
- **Real deadlock still found**: `t/abba.c` (ABBA with weak-CAS spinlocks)
  with -g reports "Deadlock detected", the same as the strong version.
- **Randomized execution**:
  - lone.c, 1 thread × 50 iterations and 2 threads × 3 iterations, with
    -w 1, 2 and 16: 0 buggy, no livelock or deadlock.
  - C++ `t/treiber.cc` (std::atomic Treiber push/pop with
    compare_exchange_weak, a CAS-loop spinlock, and a CAS fetch-multiply),
    -x 2000 with -w 1, 2 and 16: 0 buggy, no hang.
- **C++ -g**: `t/tr2.cc` (one push and one pop per thread, plus the
  fetch-multiply) terminates. It explores 46880 executions with the default
  -W 1, against 320 with -W 0 or with strong CASes. That is slow, but finite
  and not a finding. The full treiber.cc does not finish in 300 s with -g;
  the strong version finishes with 7936 executions. These retry loops are
  ones the pass does not mark, so -W bounds them, as documented.
- **Old plugin** (/home/bdemsky/mc/c11tester-llvm/build/libCDSPass.so,
  d4952fc) with the new runtime: weak-cas-counts, -two, -spurious,
  -retry-bound and -lone-retry all give the -W 0 counts (2, 2, 2, 4, 1),
  with no spurious failures and no crash, in both -g and randomized execution.
- **compare.py**:
  - On weak-cas-two it reports OK (5).
  - On weak-cas-counts and random program p103 it reports DIFF, because
    GenMC drops executions (the documented 3 vs 4; 54 vs 57, and the oracle
    gives 57).
  - The CW marking matches GenMC's output (`CRrlx` at i-1 followed by
    `CWrlx` at i). A strong CAS always has CW exactly when it succeeds, so
    the extra bit cannot split one execution into two classes or merge two.
  - The temp-file change works.
  - Side note (not new): in a worktree the default GenMC path resolves to
    benchmarks/ref/..., so `GENMC=` has to be set.

## Findings

### Minor 1: -W 1 and randomized execution's never-twice rule both hide a bug that needs two spurious failures in a row

`gate7/t/try2.c`: one thread, a 2-attempt trylock on an uncontended lock,
and the common wrong assumption "both attempts failed, so someone holds
it":

```c
static bool trylock2(void) { for (int i = 0; i < 2; i++) { int e = 0;
  if (atomic_compare_exchange_weak_explicit(&lk, &e, 1, memory_order_acquire, memory_order_relaxed)) return true; }
  return false; }
void *t(void *a) { if (!trylock2()) assert(atomic_load_explicit(&lk, memory_order_relaxed) != 0); return 0; }
```

Output:

```
-g            : TruSt: complete executions: 2, buggy executions: 0
-g -W 2       : [BUG] assertion ... line 10; buggy executions: 1
-x 5000 -w 1  : Number of buggy executions: 0      (can never fail twice in a row)
GenMC v0.20   : Assertion violation ... (2 executions)
```

- The -W bound is documented, but randomized execution cannot find this bug with any
  -w value.
- With a second contending thread, real failures expose the same wrong
  assumption, which limits how realistic the miss is. A single-threaded
  "N attempts on an uncontended word" is uncommon. I rate this minor.
- If anything is done: mention in doc/genmc-mode.md §4.6 that -W NUM ≥ N
  is needed for bugs that need N spurious failures in a row, and that
  randomized execution never finds them.

### Pre-existing (not from this change): randomized execution crashes on an ABBA spinlock livelock

`gate7/t/abba.c` (weak) and `abbas.c` (strong), run with `-x 1000` under
`ulimit -v 8000000`, exit with status 139: "execution process ... exited
with status 139; run aborted". The segfault occurs inside
`actionlist::addAction` / `build_may_read_from` / `initialize_curr_action`,
probably memory exhaustion while two threads spin forever.

- The strong-CAS version and the wt-next runtime (bc58677) crash the same
  way, so this change did not cause it.
- -g reports the deadlock correctly.
- The expected randomized execution result would be a deadlock or livelock report, not
  a crash. This should go to the tool-issues list.

## Not findings

- The GenMC count differences documented in weak-cas-counts.c.
- The GenMC failure-order difference in fo1.c (ours is correct).
- The -g slowdown on retry loops the pass does not mark.

## Triage (coordinator, 2026-12-10)
No majors. Minor (-W 1 hides two-in-a-row spurious bugs): doc note added in the merge. Pre-existing
randomized execution segfault on a livelock: TI-12. Merged: next e99fbaf, llvm21 fast-forwarded; lib-next updated
(both files together); regress 503/503 with the new plugin.
