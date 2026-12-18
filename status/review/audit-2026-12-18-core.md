# Core runtime audit: `next..codexfix`, 2026-12-18

Scope: the 20 commits in `git log next..codexfix` (wt-codexfix, already-built libmodel.so).
Baseline: lib-next/libmodel.so. Plugin: lib-next/libCDSPass.so throughout.
Focus: datarace.cc, clockvector.{h,cc} (ClockChains column reuse), execution.cc
(ActionHistory/WriteHistory blocks, settled RMWs, the `prior` quick refusal, the fence
index), sccheck.cc and scorder.cc (C++20 rules, fixedCpp20, HB prefix reuse), trust.cc
(revisit index, plain-store index, settled-RMW filter), actionlist.cc and threads.cc.

## Verdict

I found **no verified major correctness issue**. Every differential test below agreed
with the baseline, and where available with GenMC. There is one verified **minor**
issue: a test-harness dependency.

## Findings

### m1 (minor): `test/regress/pass-spin-cas-retry.c` depends on a CDSPass default that lib-next's plugin lacks

- Where: test/regress/pass-spin-cas-retry.c:1-9.
  - Commit 2f8a3b4 removed `// CFLAGS: ... -mllvm -cds-strict-cas-retry`.
  - The test now relies on a newer plugin whose default is strict.
- Repro: `CDSPASS=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so test/regress/run.sh test/regress/pass-spin-cas-retry.c`
  - Expected: 3 complete executions, 0 blocked.
  - Got: `TruSt: complete executions: 2`, `blocked executions: 1`.
  - The same binary gives the same result with lib-next's libmodel. The runtime is not at fault.
  - It is the only failure in the full suite: 2086 passed, 2 failed (both lines of this file), 2 skipped.
- Fix:
  - Put back `// CFLAGS: -Xclang -load -Xclang @CDSPASS@ -mllvm -cds-strict-cas-retry`. lib-next's plugin accepts it.
  - Or add a `// REQUIRES-PASS:` line naming the new default.
  - pass-spin-cas-retry-report.c already passes the option explicitly.

## Not regressions (the same result with lib-next)

The GenMC comparison (compare.py, `-M genmc`) on correct/litmus, data-structures,
infr, ipr, lapor, saver, sr, synthetic and weard, plus wrong/*, shows these DIFFs.
Each one behaves the same under lib-next:

- **data-structures/qspinlock (N=2).** We report a write/write race at 0x...8144 (thread 2 / thread 3); GenMC reports none.
  - lib-next reports the identical race and execution counts.
  - It predates this branch and is worth a separate look.
- **saver/spin-load (c11=3, genmc=1) and saver/spin-cas5 (c11=2, genmc=3).**
  - The counts are identical to lib-next's.
  - Both are plugin and spin-assume questions.
- **wrong/memory/\*, wrong/infr/alloc-\*.** These are freed, uninitialised and OOM checks that C11Tester does not implement. They are unchanged.
- **litmus W+JW (rf-sets VALUES).** The values differ only in the `pthread_t` handle value (1 vs 2). The reads-from sets are equal.

## Evidence that the risky changes are behaviour-preserving

The scratch (generators and binaries) was deleted after the run.

- **lapor/N-reads-lock N=8.** This is the one compare.py timeout. Both libs hit the 300s limit, so it is not a regression.
- **compare.py on correct/synthetic.** The run was stopped while on the big* tests, after all the others had completed.

- **TruSt, random litmus (150 programs).**
  - 2-4 threads; mixed orders, RMWs, strong and weak CAS, all fence kinds, plain accesses.
  - Run `-g -G -M rc11` and `-M genmc` under both libs.
  - Complete, buggy and blocked counts were identical in 300/300 comparisons.
- **Column reuse (ClockChains).**
  - Variants: the same programs after 16 joined no-op threads (every worker reuses a column); one variant also joins t0 before creating t2.
  - The new lib against lib-next (rc11 and genmc): 160/160 identical.
  - The new lib, `-M cpp20`, with and without reuse: 150/150 identical.
  - Hand-written tests, one per case. All agree with lib-next.
    - A concurrent long-lived reader that synchronises only through a reused-column thread: no race when synchronised, a race when not.
    - 66+ threads with memset and memcpy across 64 KiB leaves.
    - tids above MAXTHREADID (expanded records).
- **Race detection (batched, uniform and compressed shadows).**
  - 120 random programs with 1-8 byte scalar accesses at 64 KiB boundaries.
  - memset and memcpy of 1 B to 140 KB across leaves, and atomics.
  - TruSt `-G`: the counts and the set of distinct race reports were identical in 120/120.
- **Randomized execution consistency (block summaries, the `prior` refusal, the C++20 fixed-S rules).**
  - `--validate-sc` (C++20) on all random programs (200 executions each), the reuse variants, and 40 programs with 40-100 threads.
  - Thread counts of 40-100 exercise ActionHistory and WriteHistory blocks (≥64 columns), with and without joins mid-creation.
  - Result: 0 inconsistent, 0 not linearizable, 0 uncertified.
- **Collection.**
  - `-m 1 -f 1` and `-m 1 -f 1 -r` on the reuse and wide programs.
  - No crashes, assertions or early ends.
- **State leaking between executions.**
  - `--restore=inproc --restore-check=1` in TruSt (random, reuse, race) and in randomized execution (random, reuse, wide).
  - 0 mismatches.
- **C++20 against RC11 counts.** On the random set they are identical, so there is no spurious strengthening.
- **GenMC.**
  - correct/litmus: 163/163 OK, and rf-sets give 163 MATCH and 2 VALUES (above).
  - The other correct/* directories have no new DIFFs.
- **Regression suite.** 2086 passed; the 2 failures are m1.

## Code arguments checked (no defect found)

- **ClockChains read and clamp.**
  - A reused column is taken only by a thread the joiner creates after the join, so the old lifetime's finish happens before every action of the new one.
  - `value <= previous_end → 0` and `value > end → end` are therefore sound decodings.
  - max and min commute with that monotone decoding, so merge, minmerge and computeMinimalCV are correct.
  - A CV that knows a reused tid only through the creator gets 0 for it from the previous_end clamp.
- **The fence lookup and mo-graph reachability under reuse.**
  - get_last_seq_cst_fence bounds its search by `chains.end(tid)` and checks the tid.
  - lastFenceBefore and fencePriors use raw column clocks, which is sound because seeing a later lifetime means seeing the whole earlier one.
  - The CycleGraph's implicit same-column reachability follows from hb plus write-write coherence.
- **ActionHistory and WriteHistory block caches.**
  - add, remove, the stale-width path in merge_composite and the read→RMW upgrade all call `changed()`.
  - Tails are re-validated with coversColumns, which equals the walk's happens_before test under reuse.
  - Filters (SC, second RMW, stale width) and `may_read_first` match the per-chain walk.
  - Summaries are off with -m, with TruSt and with a local SC fence.
- **sccheck.**
  - The prefix-reuse inputs fully determine hbAct(i,j) for committed events.
  - The batched rows rely on visibility being a per-thread prefix, and sorting keeps that true with ties among plain stores.
  - The eco and fr construction matches the old matrices.
  - The links-based co closure and search are equivalent to the old location filters.
- **Revisit index.** A skipped run is po-prefix closed under porfContains, and the indexed path is used only outside replay.
- **actionlist inline storage.**
  - No inline per-location node pointer is held across a mutation.
  - The global trace and write lists use stable nodes, and action_list_t objects are heap-allocated.
