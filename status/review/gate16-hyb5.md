# Gate 16: hyb5-sc (hybrid step 5, RC11 SC in randomized execution and the window S-cut)

Reviewed: `git diff be81cd1..hyb5-sc` (bd29053, f6d9932, 6bbd0e7, 2946ce9) in
/home/bdemsky/mc/benchmarks/wt-hyb5.  I used the worktree's libmodel.so (`make`: up to date) and
CDSPASS=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so.  The baseline was lib-next/libmodel.so.
For timings I also used a fresh build of be81cd1 (`git archive`, scratch `base/`).  Scratch files
are in /tmp/claude-1000/-home-bdemsky-mc/efc0dfd8-5f87-445e-a2b3-2104f59a79dc/scratchpad/gate16/:
* `h/lit.py`: the outcome-set harness;
* `h/gen_lit.py`: the random litmus generator;
* `lit/`: the reproducers;
* `wo/`: the window-oracle runs.

**Verdict: 2 majors.**  Both are in the SC give-up path, and neither is a regression from the
baseline's outcomes.
1. A give-up execution can be RC11-forbidden, and randomized execution reports its bugs as ordinary bugs: false
   positives.
2. A give-up execution's recorded script does not replay: live ≠ replay.

The W/L/R propagation held up under every test I ran, apart from the give-up-related gap (minor 1).
The S-cut and its "exhaustive" claim held up on about 8,400 windows.  No-SC randomized execution costs +7.5% on
my bm_atomic, against a 3% budget (minor 2).  Plain -g is unchanged.

## What was checked

* **Regression suite.** `test/regress/run.sh` in full: **736 passed, 0 failed**, which matches the
  author's count.

* **Outcome sets, randomized execution against -g** (`h/lit.py`).
  * **How it works.** Each program is compiled with a wrapper.  The wrapper joins every created
    thread and then reads every global with a relaxed load.  `--record` writes a script for each
    execution.  An outcome is, per thread, the sequence of (site, value) its reads returned, plus a
    bug flag.  Only complete and buggy executions are kept.
  * **What is compared.** The outcome set of -g against three randomized runs: new (`-x` per seed,
    several seeds), baseline (lib-next) and `--random-sc=c11`.

  * **GenMC `tests/correct/litmus`** (first variant of each, 116 programs, `-x2000` × 3 seeds):
    * new randomized execution never reaches an outcome that baseline randomized execution does not;
    * no -g outcome that baseline randomized execution reached is lost;
    * new randomized execution removes RC11-forbidden outcomes that the baseline reached: 2+2W+2sc+scf, RWC+syncs,
      W+RWC, Z6+acq and peterZ;
    * the one "new outside -g" is W+JW.  It stores a `pthread_t` value, which differs between modes,
      so it is an artifact;
    * 9 programs miss -g outcomes under both baseline and new randomized execution: IRIW-acq-sc, WWmerge1/2,
      Z6.U, inc+inc+RR+W+RR, psc-ar, psc-base-notin-ar and others.  All of these are cases where S
      would have to contradict porf (see constraint 1).

  * **360 random litmus programs** (`h/gen_lit.py`, seed 7, `-x1000` × 3 seeds):
    * the shapes are SB, R, 2+2W, S, MP, LB, IRIW, WRC, RWC, Z6, W+RWC, 3SB, RELSEQ (an RMW in a
      release sequence), USB/U2W/WWU (RMWs) and CASB (CAS with SC success and relaxed or acquire
      failure);
    * memory orders are random per access, with SC fences in random gaps;
    * 342 programs match exactly, and 29 lose only RC11-forbidden outcomes the baseline had;
    * one RC11-allowed outcome the baseline reached is lost (constraint 1);
    * there are no new RC11-forbidden outcomes outside give-ups.

* **`--validate-sc`** (`-x500`) over the 360 random programs: 0 NOT RC11-consistent and
  0 not-linearizable executions.  Give-ups occur in 2 programs (CO, WWU: 2-7% of executions).
* **`--validate-sc`** (`-x200`) over the rest of the GenMC corpus (`correct/*` and `wrong/*`,
  217 programs ran):
  * 4 programs flagged executions;
  * barrier, barrier-lock and no-inline are artifacts of my wrapper.  It makes atomic 4-byte loads
    of plain 8-byte fields, and the programs are clean without the wrapper;
  * **psc-wb-fixpoint** is real: it gives majors 1-2 and minor 1.

* **W propagation by code**, checked against RC11's psc_base and psc_F:
  * hb, sb and rf can only point forward in execution order;
  * L/R as implemented: `>=` is right.  Equality needs F with b hb F hb a, which is a coherence
    cycle anyway;
  * RMW: the read part's L is kept out of W(rf), and `addRMWEdge` raises the moved successors;
  * the binary searches are valid: per-thread fence cvs are monotone;
  * the walk's cut-off invariant holds, because R(z) only changes by later, larger fences;
  * `w_modification_order` edges always point to the newest write, so they are forward.
* **SC fences on both sides, same thread, and RMWs that are SC on one half** (CAS seq_cst/relaxed,
  seq_cst/acquire) are all covered by the random corpus.  No validator failure.

* **Windows, oracle** (`test/trust/window-oracle.py --execs 5 --cuts 3`) over the 360 random
  programs and the 116 GenMC litmus: 8,401 windows, with the cut and with `--window-no-cut`.
  * The window's executions with the cut were never a superset of -g's.
  * "Exhaustive" never came with a lost execution.
  * 1,012 windows reported an S-cut loss.  480 were refused as uncertified.
  * 4 failures, all in the `--window-no-cut` comparison (minor 3).
* **Windows, dropped prefix events** (prefix events at locations outside the window).  This is
  sound by case analysis:
  * a psc edge that runs backwards across the cut ends at a prefix event b, and starts at a window
    event a or a window SC fence;
  * the scb or eco step into b is mo, rb or hb|loc at b's location.  Its source is a window event,
    or a prefix event hb-before a prefix fence.  In both cases the location is a window location,
    or the prefix event is a fence, and all of those are kept;
  * hb itself comes from clock vectors, not from the kept events.
  * I found no counterexample through SC fences or a third location.  The oracle's 8,401 windows
    are consistent with this.

* **Performance**: see minor 2.  -g on an SC program (3 threads, RMW, SC store, fence and
  relaxed accesses, 1536 executions): 1.85-1.96 s against 1.87 s.  linuxrwlocks `-x2000`:
  1.99 s against 2.01 s.  SC randomized execution (bm_atomic with seq_cst): 1.24 s against 1.09 s, +14%,
  for information.

* **Sessions and scripts**:
  * the `session-sc.c` flows pass;
  * an sc-free script follows its reads-from and is reported (the `SC:` summary line), never
    silently;
  * a randomized mode script that RC11 now refuses diverges, with a message;
  * a give-up execution does not replay (major 2).

## Majors

### M1. Give-up executions can be RC11-forbidden, and their bugs are reported as real

When every candidate is refused, randomized execution reads one anyway (`process_read`, `scGiveUp`).  The
execution goes on, and an assertion it hits is reported as an ordinary `[BUG]`.  Nothing says that
the execution is uncertified or possibly not RC11.  The run-end `SC:` line gives only a count.

Reproducer: `lit/pscwb_assert.c`.  It is GenMC's `correct/synthetic/psc-wb-fixpoint` with the
assumes turned into an assertion:

```c
atomic_int x, y, z; int ry, c, b, d;
void *thread_1(void *u) { x = 1; ry = y; return NULL; }
void *thread_2(void *u) { atomic_store_explicit(&x, 2, memory_order_relaxed); atomic_thread_fence(memory_order_seq_cst); c = atomic_load_explicit(&z, memory_order_relaxed); return NULL; }
void *thread_3(void *u) { y = 1; b = x; return NULL; }
void *thread_4(void *u) { atomic_store_explicit(&z, 1, memory_order_relaxed); atomic_thread_fence(memory_order_seq_cst); d = atomic_load_explicit(&x, memory_order_relaxed); return NULL; }
int main(){ /* create the four threads, join them */ int fx = atomic_load_explicit(&x, memory_order_relaxed);
 assert(!(ry == 0 && b == 2 && fx == 1)); return 0; }
```

Results:
* `-g`: 40 executions, 0 buggy.
* GenMC `-rc11`: "No errors were detected", 40 executions.
* Randomized execution `-x2000 --seed 1`: **22 buggy**, with `SC: in 258 executions randomized execution could not keep S`.
* Baseline: 119 buggy, so this is pre-existing.  The branch reduces it but does not remove it.
* With the assertion replaced by a print (`lit/pscwb2.c`, 3 seeds × 5000), the 5 outcomes that -g
  forbids occur only in give-up executions: 192 of 1,186 give-ups.
* `--validate-sc` on the joined program: 5 executions are "NOT RC11-consistent", and all of them
  are give-ups.

Give-ups are not rare on small SC programs:
* 7-9% of executions here;
* 2-7% in 2 of the 360 random litmus programs.

Suggested fix: on a give-up, abandon the execution (restart it, or stop it unreported).  At least,
mark the bug report as "uncertified: possibly not RC11", so that a user never sees an unmarked
false positive.

### M2. A give-up execution's script does not replay (live ≠ replay)

Live, randomized execution reads the refused write X and records `rf=X`.  On replay, X is tried first.  It is
refused again and removed from `rf_set`, so `pickRF` cannot find it among the remaining
candidates, and the script diverges.

Reproducer: `lit/giveup2.c`.  x=1 and x=2 are relaxed writes; each is followed, through a
release/acquire flag, by an SC fence in another thread.  Two more threads each run an SC fence and
then read x.  main joins all threads and then reads x.

```
C11TESTER="-v -x600 --seed 5 --record f%d.scr"   # execution 219 gives up at main's read
C11TESTER="--replay f219.scr"
=> script f219.scr diverged at step 38: the write it names cannot be read here ...; the other candidates: plain:0 2.2=1
```

So a bug found in a give-up execution (M1) cannot be reproduced from its script.  The same script
with an `sc-free` line added replays exactly (`trace hash matches`).

Suggested fix: the recorder writes `sc-free` (or a per-step marker) when the execution gave up.

## Minors

1. `sc_certified` can be true when the execution order is not a psc linearization.
   * Cause: lazy mo leaves a pair of writes unordered when both orientations are already backward.
     Nothing is refused until a later read forces an edge, and that may never happen.
   * Reproducer: psc-wb-fixpoint joined (`lit/pscwb.c`), `--validate-sc -x3000`: 47-57 executions
     are "not linearizable in execution order" while certified.
   * A window opened in such a prefix (seed 11, execution 81, `--window 15`) prunes every completion
     and says "exhaustive modulo prefix-first order (6 candidates rejected)".  This is vacuously
     true, but the doc's "the prefix is RC11-consistent with its own S" is false here.
2. No-SC randomized execution costs +7.5%, over the 3% budget.
   * bm_atomic: 4 threads × 2000 iterations of acq_rel RMW, acquire load and plain write, `-x50`,
     7 reps: 1.17-1.18 s against 1.09-1.10 s.  This is my own reconstruction of bm_atomic; the
     author reports +2.1%.
   * Removing the two `scOn()` tests in `CycleGraph::getNode` and `addNodeEdge` recovers about 3
     points.  `scOn()` is out of line and calls `trust_mode()`; cache a flag instead.
3. `window-oracle.py` fails on random programs g147_CO and g273_CO (2 cuts each).
   * The failing check is `--window-no-cut` against -g.  Randomized execution's 29.3 fence edges fix prefix mo
     (2.2 → 3.4), so the no-cut window cannot reach the -g execution with 3.4 → 2.2.
   * The cut run correctly reports it as a cut loss.  The doc claim that no-cut windows equal -g is
     wrong for such prefixes.
4. In `process_read`'s sc-free path, when the first (C11-rules) `r_modification_order` succeeded
   but the C11-off one fails, the edges come from the `force` priorset.  That silently drops
   coherence edges that would close a cycle.
5. `--random-sc=c11` is not in a recorded script's `options` line.  A script recorded with it, and
   replayed without it, diverges wherever RC11 refuses.
6. Docs:
   * mode-switch-design §4 says randomized execution loses outcomes "whose S contradicts hb"; it is porf (see
     constraint 1);
   * genmc-mode.md "Changes against the C11 rules" implies that only RC11-forbidden executions go
     away, which constraint 1 contradicts.

## Constraints

1. **S = execution order loses RC11-allowed outcomes that the baseline reached.**  This is the
   answer to question 1.
   * It is inherent to the design: the execution order must contain porf, and RC11's S need not.
   * Reproducer (`lit/iriw_lost.c`, generated g346):

     ```c
     T0: x=1 sc   T1: y=1 rel   T2: a=x rlx; b=y sc   T3: c=y acq; fence sc; d=x sc
     ```

     The outcome a=1,b=0,c=1,d=0 is RC11-allowed: -g reaches it and GenMC reports the assertion.
     Randomized execution `-x20000 --seed 9`: 0 for the new rules, 65 for the baseline, 65 for `--random-sc=c11`.
   * psc gives b → F3 (rb, then hb into the fence), F3 → d (sb) and d → x=1 (rb).  porf gives
     x=1 → a → b.
   * Rate: 1 of 360 random programs, 0 of 116 GenMC litmus.  Pre-existing porf-vs-S losses
     (IRIW-acq-sc and others) are unchanged.
2. Give-ups make prefixes uncertified, so their windows are refused.  On small SC programs this is
   2-9% of executions (see M1).
