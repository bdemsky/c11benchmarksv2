# Gate 60: TI-54 (ti54, 5e2bd9f + 43a822a): composite mixed-size locations

Verdict: **not mergeable as is.** The shared_ptr cases are right (counts 4 and 36 checked by hand, no false bugs, windows open after a release). But the general mixed-width design gives a false bug in both modes, and makes -g miss bugs it found before. Both are regressions against lib-next on small programs.

Repros are below. Build like run.sh does for C: `clang-21 -I test/trust/shim -include test/trust/shim/genmc.h -I include -O1 -g -fpass-plugin=$CDSPASS X.c -L. -lmodel -lpthread`, and run with `C11TESTER=-g` or `-x1000`.

## Majors

### M1: false coherence bug: a narrow store's other bytes are "memory's", but its mo place is not after the write they came from
```c
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; } u;
static void *wlo(void *a) { atomic_store_explicit(&u.d[0], 1, memory_order_relaxed); return 0; }
static void *whi(void *a) { atomic_store_explicit(&u.d[1], 1, memory_order_relaxed); return 0; }
static void *rd(void *a) {
	uint32_t r1 = atomic_load_explicit(&u.d[0], memory_order_relaxed);
	uint32_t r2 = atomic_load_explicit(&u.d[0], memory_order_relaxed);
	assert(!(r1 == 1 && r2 == 0));	/* CoRR on d[0]: never fails on hardware */
	return 0;
}
int main() { (void)atomic_load(&u.q); /* merge */ ... create whi, wlo, rd; join; }
```
- ti54: `-g` gives 1 complete and 1 buggy execution. `-x1000` gives 180 buggy.
- Without the merging load, ti54 gives `-g` 3/0 and `-x1000` 0 buggy. lib-next with the merging load gives `-g` 3/0.

The order of events:
1. whi runs first and writes the composite value (lo=0, hi=1).
2. wlo writes (lo=1, hi=1).
3. The two writes are not mo-ordered (no hb between them), so rd reads wlo's write and then whi's. It sees lo go 1 → 0.

This is the case the brief asked about. It also happens in -g, where a write can be placed mo-before a write it took bytes from. The fix must keep a narrow store's other bytes consistent with its mo predecessor. Two options:
- Make it mo-after the write its bytes came from (the latest), as an RMW is.
- Compute its bytes from its mo predecessor when it is placed.

-g also explores only 2 of the 3 coherent outcomes here: (0,0) is lost.

### M2: -g misses behaviours, and bugs, once narrow writes come before the merging access
```c
union U { _Atomic uint64_t q; _Atomic uint32_t d[2]; } u;
static void *A(void *a) { atomic_store(&u.d[1], 1); atomic_store(&u.d[0], 2); return 0; }
static void *B(void *a) { assert(atomic_load(&u.q) != 0); return 0; }	/* SC: B before A fails */
int main() { create A, B; join both; }
```
- ti54: `-g` explores **1 execution with 0 buggy, and calls it complete**. `-x1000` gives 494 buggy. lib-next `-g` finds it (1 buggy).
- With A's stores relaxed: ti54 finds the bug in neither `-g` (1 execution) nor `-x1000` (0 buggy). lib-next `-g` finds it.
- A 3-thread variant (A stores hi then lo; B loads the wide value; C loads hi and then lo): ti54 `-g` explores 1 execution and B only ever sees the final value. Randomized execution sees more.

Cause: in TruSt's order, A's narrow writes run before B's wide load, which does the merge. The merge write takes memory's contents (the final value). The older writes are then unreadable:
- the first part's writes are marked stale_width, so only narrow reads may read them;
- the other parts' writes are dropped.

So B can only read the merge write or later writes, and no backward revisit can give it the older values. The merge point fixes one execution order into the graph. This is exactly the replay and merge-point dependence the brief asked about: a merge after narrow history loses every rf choice older than the merge.

Why the shared_ptr counts survive: there, a stale count read never changes control flow except at the unique value, which a concurrent owner cannot produce. General mixed-width code (seqlocks, packed flags, tagged pointers written by halves) is hit. A fix needs either composite values for the pre-merge writes (at least for the hb- and mo-ordered ones), or the merge write's value and mo choices explored.

## Checked, no major
- Counts, by hand:
  - 2 owners: 4. There are 2 mo orders of the two decrements. In each, the second owner's 64-bit load reads the initial value or the first decrement. The first owner's load can only read the initial value (CoRW).
  - 3 owners: 36 = 6 orders × 1 × 2 × 3. The last owner's load has 3 choices; reading the second decrement takes the unique path, which has no RMW.
  - Both match -g. window-oracle on ti54-sp-release3.cc passed (36 windows).
- Freed-location window fix: a window after the last release, with main reading plain data that the other owner wrote before its release (hb only through the dropped refcount RMW), opens, and `explore` gives 1 execution with no false race. Race hb comes from the execution's clocks, so dropping the freed location's events lost nothing here.
- Same-size path: one loc_width lookup per newly explored sized access, now also in -g. The other added checks are `n_merges`/`sub_size` tests and a stale_width test per rf candidate. Negligible.
- Runs:
  - fork-replay: 58/0.
  - window-oracle on mp.c, sp-release3 and mixed-width: ok.
  - coh.c fails the oracle, as M1 predicts: no exhaustive line, because it is buggy.
  - run.sh (CDSPASS lib-next): 1892 passed, 0 failed.

## Minors
- The merge write passes on every part's latest synchronization, and any composite write carries the other bytes. So a narrow acquire of lo synchronizes with a release store to hi. This is false hb, which hides races: a missed misuse, not a false bug.
- A narrow event recorded before the merge, when replayed after the merge in a revisit (csub=0 but loc_width is composite), is redirected to the composite while its graph rf is a narrow-location write. Not reproduced; possible divergence.
- Merge-write identity `k = -2 - W` with the init ctid: a location freed and reused gets the same id. Probably harmless, since forget_location clears merge_writes.
- The merge write's `rfcv` is the join of the parts' *latest* writes only. When it is mo-placed after the first part's tails but other parts have mo-incomparable maxima, latest_write_at takes the highest seq. That is fine for sync, but the value (memory) may not equal any mo-max combination (the same root as M1).

## Follow-up: d5a9e9d (run-wide merged blocks, narrow stores as exchanges, -g restart)
Verdict: **M1 and M2 are fixed; no new major.** Scratch repros are in gate60/.
- **M1 is fixed.** coh.c gives `-g` 12 complete, 0 buggy, and `-x1000` 0 buggy. 12 is the composite count: 2 mo orders of the two exchanges × 6 coherent (r1, r2) pairs.
- **M2 is fixed.**
  - miss.c: `-g` finds the bug (1 buggy, 2 complete); `-x1000` gives 478 buggy.
  - The relaxed variant (m1.c): `-g` 1 buggy; `-x1000` 695 buggy.
  - mp.c: `-g` explores 18 executions. B's wide load reads all 3 of {0, 0x100000000, 0x100000002}. C's (hi, lo) pairs come out in exactly the expected 2/1/1/2 split.
- **Counts: 8 and 62 are right, under merge-from-first-access semantics.** I counted by brute force over RC11 executions of the composite {use, weak} (scratch count.py). My earlier 4/36 wrongly assumed main's copy for the second thread happens-before the first thread's events. In fact `std::thread b([sp]...)` copies after thread a has started.
  - release3: 62.
  - release2: 4.
  - shared-ptr-threads: 8, by hand. There are 3 mo orders of {R_a, C_b, R_b}, giving 1 + 4 + 3 executions. Main's load after the joins reads (1,1) and takes the unique path.
  - None of these executions combine values incoherently or from stale parts.
- **Runs:** run.sh on ti54-*, shared-ptr-threads and window-mixbug passed 39/0. I did not re-run the full run.sh or fork-replay.
- **New minors:**
  - Composite coarsening loses store buffering on adjacent narrow atomics in a merged block. sb.c (a 64-bit load, then relaxed SB on `d[0]`/`d[1]`): r1 == r2 == 0 is found in neither mode, while lib-next finds it (`-x1000`: 271 buggy). This is a missed bug, not a false one, and 43a822a already lost it. But the "lost" note in check_access_width names only out-of-order narrow reads; it should also name SB and other store-buffer outcomes inside a block.
  - A -g restart zeroes the counts and the seen hashes. Any bug that the discovering execution reported is no longer counted; that is intended, but say so in the restart message.
  - Address-keyed blocks carry over to other objects at the same address. I could not reproduce harm: sbr.c (reuse of a freed block) still finds SB, and clob.c (an atomic next to a plain field) is not clobbered.
