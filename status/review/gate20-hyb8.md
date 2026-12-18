# Gate 20: hyb8-mutex (hybrid step 8, chain framework plus mutexes, `--prim=event`)

Diff: `git diff 16748a1..hyb8-mutex` (commits d286367, 9a56823, 72aebe7, 4bac256, 491ba56; next merged at 42532a2).
Worktree: /home/bdemsky/mc/benchmarks/wt-hyb8.
Scratch: /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate20/

Baseline: lib-next/libmodel.so changed to eeee977 at 11:37 while this review was running, so every
base-against-new number below comes from a build of 16748a1 made for this review
(scratch `base16748/`, a git worktree; removed at the end).

## Verdict

**One major (M1): under `--prim=event`, `-g --replay` and window-script replay break at the first lock
that reads a mutex's initial write.** That covers every mutex program. Everything else checked out:
parity, windows, randomized execution behaviour and speed, deadlock detection and recording. Fix M1, add a
regression test, and the branch is ready to merge.

## Major

### M1. Script replay in trust mode cannot match `rf=plain:0` on a lock

The recorder names a lock that read its chain's initial write (`init_w`, a NONATOMIC_WRITE) as
`rf=plain:0`. `ScriptController::matchRF`'s SRF_PLAIN case compares values with
`valequals(c->get_write_value(), s->rfval, read->get_access_size())`. A lock action's
`access_size` is 0, so `valequals` reaches its `default:` branch. That branch returns false, or
calls `ASSERT(0)` in a CONFIG_ASSERT build. In randomized execution the mismatch is hidden: the `!trust_mode()`
branch sets `dropAll`, and `chain_note_random` ignores the result. In trust mode (`-g --replay`, or
a window part being reproduced) the script diverges.

Reproducer (scratch `scr/`; `bug.c` is a 3-thread mutex and atomic program with an assert):
```
C11TESTER="-g --prim=event --record bug-%d.scr" ./bug     # 1 buggy execution: bug-43.scr
C11TESTER="-g --replay bug-43.scr" ./bug
  -> script bug-43.scr diverged at step 7 (line 16): no plain store of that value is a candidate
     (candidates: plain:0); the action: [4.2] lock ...; script failed
C11TESTER="-g --replay abba-5.scr" ./abba                 # ABBA deadlock script: same, at step 5
# the same program with --prim=word: -g --replay b-43.scr -> trace hash matches, buggy
# window script: --prim=event --window 3 --seed 7 -x 3 --record w-%d.scr on win/w_multi.c,
#   then --replay w-1.scr -> diverged at step 6: [2.2] lock, candidates plain:0
#   (all 4 complete window scripts at --window 3 and --window 6 fail; at --window 9 and 12,
#   where the locks read inside the window read unlocks, they match)
```
Effect: a recorded `-g --prim=event` bug, or a window execution, cannot be reproduced under `-g`
or as a window script. The run reports a failed script, so the failure is not silent, but replay
does not work for any mutex program. Replay in randomized execution works (see Scripts below), and so do
`continue` and fork/replay in sessions when no lock inside the window reads an initial write.
That is why prim-event-window.c and the oracle pass.

Fix: compare values at a lock-word width (8) when the read is a lock action (or when
`access_size` is 0). Better still, match the candidate by identity: a chain has exactly one
NONATOMIC_WRITE, its `init_w`. Add a regress line `-g --prim=event --replay` on a recorded mutex
script.

## Minor (one line each)

- m1. Failed-trylock hb divergence (known) changes counts, not verdicts: `regress/trysig3.c` (T3 locks, writes d, unlocks; T1 locks and unlocks; T2's failed trylock reads h and d) gives word c=18 b=13 p=11 and event c=22 b=13 p=11. The outcome sets are equal; only multiplicities differ. I found no race or assert verdict that differs: any execution where the word's failed-CAS sync hides a race has a twin where the trylock reads the earlier holder's lock and races in both encodings. prim-compare would flag such a program as DIFF.
- m2. `-g` with `--prim=event` explores executions where a trylock fails by reading a stale held write. Randomized execution cannot follow them (its trylock reads the chain's end): the oracle skipped 16 cuts on w_rec.c and w_spin.c, and randomized execution `--replay` of those `-g` scripts diverges ("2.2 is not a candidate (candidates: 2.4)"). This is a stated constraint; the docs could say that such `-g` bugs do not replay in randomized execution.
- m3. `chainCandidates` cost grows with the length of one thread's run of failed trylocks: the CoRR loop scans every earlier chain read whose seq is at least bseq, and does a `findStamp` for each. A run of k failed trylocks or timedlocks therefore costs O(k^2) per execution, against O(k) for word. Reproducer: `regress/timedloop.c` under -g, where execution i has i failed timedlocks. Executions explored: word 3202 in 10 s and 7424 in 40 s; event 1575 in 10 s and 2642 in 40 s. The growth exponent is about 0.6 for word and 0.37 for event, which fits quadratic cost per execution. Bounded loops are not affected: trymany N=200 takes 31 s with event and 41 s with word; timedg N=300 takes 66 s with event and 74 s with word. Fix: scan only each thread's last chain read that happens before the read (po and CoRR make that thread's earlier reads read older writes), which costs O(threads). This matters before event becomes the default (step 13).
- m3b. The thread loop `for t <= nthr` over [b, end] costs O(threads x stale writes) per lock. It was not measurable here.
- m4. Docs: the `-g` replay limitation in M1 is undocumented (it should go once fixed).

## Constraints / observations (not regressions)

- c1. std::scoped_lock / std::lock with 2 or 3 mutexes does not terminate under `-g` in **either** encoding: the libstdc++ `std::lock` try-and-back-off loop is unbounded. Both encodings run out of the non-snapshotted heap at about 12,900 executions (scoped3: word at 12891, event at 12904). Event runs about 1.4x more executions per second. This predates the branch.
- c2. A timedlock retry loop that bumps a global counter on every timeout (`regress/timedloop.c`) never ends under -g in **either** encoding. The store makes each iteration effective, so the repeated-timeout rule never blocks it. This is by design and predates the branch; with a local counter (`timedn.c`) both encodings stop at 10/8/5.
- c3. The SC fence / psc divergence (`regress/scfence.c`, trylock between SC fences, SB shape) gave identical results (deadlock found in both). Re-init (`reinit.c`, `reinit2.c`, `heap*.c`, `cxx_heap.cc`) and a non-owner unlock (`nonowner.c`, `handoff.c`) gave identical counts and outcome sets.

## What was run

### Regress (run.sh)
`CDSPASS=lib-next/libCDSPass.so test/regress/run.sh` with the worktree's libmodel: **817 passed, 0 failed**.

### 1. Parity: -g --prim=word vs --prim=event (counts plus outcome multisets via -v; `cmp.py`)
Programs in scratch `regress/`. "same" means equal complete/blocked/pruned/buggy counts, deadlock and race flags, and multisets of OUT lines.

| program | result |
|---|---|
| rec.c (recursive, nested, trylock on recursive, 3 threads) | same: c=10 b=11 p=11 |
| errchk.c (errorcheck relock/unlock errors, timedlock 0) | same (has a real race between me and mt: both report it) |
| tryloop.c (bounded trylock loops, 3 threads) | same: c=513 b=221 p=526, 12 outcomes |
| tryspin.c (unbounded `while(trylock)`) | same: c=1 b=2 p=1 |
| order3.c (3 mutexes, consistent order, 3 threads) | same: c=6 b=15 p=9 |
| many.c (4 mutexes, 3 threads, rotating) | same |
| abba.c / abc.c (3-cycle) / abba_late.c (deadlock on a branch) | same; **deadlock found in both** |
| reinit.c (struct mutex init/destroy/init) / reinit2.c (init while used before) | same |
| heap.c / heap2.c (malloc+init+free x2; calloc without init) / cxx_heap.cc | same |
| spin.c (2 spinlocks, trylock) | same: c=15 b=37 p=29 |
| cxx_mutex.cc (std::mutex, recursive_mutex, try_to_lock) / cxx_timed.cc / cxx_uniq.cc | same |
| cxx_scoped2/3/3b.cc (std::scoped_lock) | both time out (c1); same outcome sets |
| trysig.c, trysig2.c (failed trylock as a signal) | same (race or assert found in both) |
| trysig3.c | counts differ (m1) |
| nonowner.c, handoff.c, scfence.c, mix_atomic.c, t1.c | same |
| cv.c (pthread condvar plus mutex) | same: c=7 b=27 p=18 |
| cxx_cv.cc (std::condition_variable, notify_one/notify_all) | same: c=26 b=39 p=33 |
| timedn.c, timedg.c (bounded timedlock retry loops, N=20..300) | same counts (timedg N=300: c=45752 in both; event 66 s vs word 74 s) |
| timedloop.c (unbounded timedlock loop with a global `tries++`) | neither terminates (c2); same outcome prefix; event slower on long runs (m3) |

prim-compare.py over the GenMC corpus (`tests/correct` and `tests/wrong`): **67 mutex variants OK, 0 differences**. 7 variants time out in both encodings. This confirms the author's result.

### 2. Windows over mutexes
`window-oracle.py --fork-replay --cuts 6 --execs 8` on prim-mutex.c and prim-kinds.c, plus new
programs in `win/`:
- w_multi.c: T1 holds A and B; T2 waits on A; T3 uses B.
- w_rec.c: a recursive mutex held twice, plus a trylock.
- w_crit.c: a window inside a critical section with atomics.
- w_spin.c: spinlocks.

Result: **296 windows, 0 failed.** 16 cuts were skipped because randomized execution cannot follow a stale
failed trylock (m2). Fork and replay agree on 312 windows and 5747 scripts. `continue` is covered by
the regress session test prim-event-window.c, which passes.

### 3. Randomized execution behaviour (against a 16748a1 build)
- Schedules: on all 29 scratch programs, the pattern of `--trace-hash` equality and action counts
  over 60 executions (seed 3) is identical between base and new, and identical in new with or
  without `--prim=event`. Raw hashes differ only because of library addresses.
- ABBA in randomized execution, `-x 300 --seed 1`: 153 deadlocks in base, in new, in new with `--prim=event`,
  and in new with `--prim=event --record`.
- Throughput (median of 9, alternating runs):
  - bm_mutex `-x 150`: 1598 ms base, 1618 ms new (+1.2%).
  - 8-thread contended std::mutex `-x 100`: 1951 ms base, 1950 ms new (0%).
  - `--prim=event` without a recorder costs the same as word.
- `-g` speed with the default word encoding: ms-queue 2991 ms base, 2936 ms new; tryloop 1909 ms
  base, 1901 ms new. No regression.

### 4. Scripts
- Randomized execution replay of `-g --prim=event` scripts works for complete runs, an assertion bug and the
  ABBA and ABC deadlocks: the trace hash matches and the bug or deadlock is reproduced. Probes
  are absent from the scripts and from the trace hash, consistently.
- Window scripts and `-g` replays fail as described in M1.

### 5. Condvar hooks (4bac256)
They are unused. `-g` (word) TruSt counts are identical between base and new on cv.c, rec.c,
spin.c, order3.c and errchk.c. cv.c also gives the same results in word and event. Regress passes.
