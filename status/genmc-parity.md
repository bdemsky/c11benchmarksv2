# GenMC parity of `-g` (2026-12-12)

C11Tester `-g -M genmc` (lib-next = next 272337c, park rule on by default;
plugin lib-next/libCDSPass.so) against GenMC v0.20 on GenMC's own
`tests/correct` and `tests/wrong`, with `test/trust/compare.py` (wt-next,
272337c).  Measurement only, no code changed.  Logs, scripts and
reproducers: `benchmarks/logs/parity/` (gitignored; repro/ holds the
reproducers named below).

## Rerun after TI-41/TI-42 (2026-12-13)

Branch ti41 (wt-ti41 90957c8 + TI-41/42 commits up to bc0f893, on next
9ea6695), plugin lib-next/libCDSPass.so = llvm21 28ad36f (TI-40),
`compare.py` from ti41 run from a scratch directory (no cwd needed),
`-j 3 --timeout 120`.  Log: `logs/ti41/full.log`.  compare.py now counts
every GenMC `Error:` line as a bug and rebuilds at -O0 a test GenMC
calls racy whose -O1 build shows no race (OK-O0).

| set | runs | OK | OK-O0 | OK* | (a) fewer | (b) more | (c) verdict | DEADLK | (d) our timeout | (d) compile fail | GenMC timeout | GenMC failed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| correct | 519 | 468 | 0 | 1 | 1 | 1 | 1 | 1 | 8 | 11 | 20 | 7 |
| wrong | 135 | 67 | 8 | 0 | 0 | 0 | 15 | 0 | 0 | 9 | 1 | 35 |
| **all** | **654** | **535** | **8** | **1** | **1** | **1** | **16** | **1** | **8** | **20** | **21** | **42** |

Changes against the first run:
- correct: spin-2cas-se (1) and spin-2cas-join2 (43) are OK (TI-40,
  P1 fixed); the other correct/ lines are unchanged (qspinlock P2,
  spin-cas5 and spin-load (e), fine-set DEADLK, ms-queue OK*, the 8
  timeouts, 11 compile failures, 7 GenMC failures).
- wrong/racy: the 8 (c) lines are OK-O0 (P4, TI-41).
- wrong/barriers/multiple-inits: OK (P5, TI-42 barrier re-init).
- The 34 former SKIPs ("GenMC errors compare.py does not parse") are
  compared: 20 OK, uninit-multi-writer-nohb x2 (TI-42 uninitialized
  heap read) and the 18 that -g already reported (read-from-null x4,
  unalloc-cas/fai/lock, join-invalid-tid x3, diff-thread-unlock,
  mixed-size-load, norev-replay, access-freed30, malloc-not-hb x4); 14
  are (c) DIFFs,
  all out of scope (genmc-mode.md §5.4): use after free (access-freed
  x2, access-freed2 x2, free-struct, stack-freed, stack-freed2),
  malloc-not-hb2 x2, allocation failure (alloc-oom, alloc-oom-huge-align),
  uninitialized stack memory and plain reads (stack-uninit, stack-uninit2,
  uninit-partial-write: -g checks atomic reads of malloc'd memory only).
- wrong/infr/alloc-invalid-align stays a (c) DIFF: -g now reports
  aligned_alloc with a bad alignment (regress aligned-alloc-invalid.c),
  but this test is single-threaded (never enters the model) and clang -O1
  deletes its unused allocation (P6, documented).
- GenMC failed is now 42: wrong/fs 26, wrong/lkmm 7, wrong/saver
  help-annot 2, correct 7 (as before).

So the remaining (c) lines are 1 GenMC difference (qspinlock, P2) and 15
out-of-scope wrong/ checks (14 memory-safety, 1 single-threaded).

Gate 54 minors (compare.py da8e806, wrong/ rerun `logs/ti41/wrong2.log`):
OK-O0 needs a race in the -O0 build (all 8 still OK-O0); when both tools
report a bug, GenMC's kind (race, uninitialized read, assertion,
liveness) must be among ours; GenMC's Annotation, Mixed-size and System
errors get their own status, GERR.  wrong/: 65 OK, 8 OK-O0, 1 GERR
(mixed-size-load), 16 (c): the 15 above plus norev-replay (GenMC: an
uninitialized plain read of `q->r`; -g: the race on it, also real; plain
uninitialized reads are out of scope).

## Summary (first run, next 272337c)

654 compare runs (564 variant files, 14 unsupported by compare.py's filter;
`args.rc11.mo.in` lines multiply variants).  `--timeout 120`, `-j 4`, 51 min
wall.

| set | runs | OK | OK* | (a) fewer | (b) more | (c) verdict | DEADLK | (d) our timeout | (d) compile fail | GenMC timeout | GenMC failed |
|---|---|---|---|---|---|---|---|---|---|---|---|
| correct | 519 | 466 | 1 | 2 | 1 | 1 | 1 | 9 | 11 | 20 | 7 |
| wrong | 135 | 46 | 0 | 0 | 0 | 10 | 0 | 0 | 9 | 1 | 69 |
| **all** | **654** | **512** | **1** | **2** | **1** | **11** | **1** | **9** | **20** | **21** | **76** |

Classification of every non-OK line:

| class | tests | verdict |
|---|---|---|
| (a) fewer complete | saver/spin-cas5 (2 vs 3) | (e) documented: we apply spin-assume where GenMC does not (genmc-mode.md §4.5) |
| (a) fewer complete | **saver/spin-2cas-se** (0 vs 1; INCOMPLETE warning) | **real, ours**: CDSPass misses this spin loop (P1 below) |
| (b) more complete | saver/spin-load (3 vs 1) | (e) documented (§4.5: GenMC's count drops runs) |
| (b) more complete | random sync/g702_004 (473 vs 459) | (e) documented: failed trylock doesn't synchronize (P3) |
| (c) verdict | correct/data-structures/qspinlock (we: race; GenMC: none) | **GenMC's**: it treats `atomic_signal_fence` as a thread fence (P2) |
| (c) verdict | wrong/racy/* (8 runs) (GenMC: race; we: none) | **harness**: clang -O1 deletes the unused racy read before CDSPass (P4) |
| (c) verdict | wrong/barriers/multiple-inits (GenMC: bug) | **real, ours (minor)**: barrier re-init not checked (P5) |
| (c) verdict | wrong/infr/alloc-invalid-align (GenMC: bug) | out of scope: `aligned_alloc(3, 9)` is not checked (P6) |
| DEADLK | lapor/fine-set 3/3 | (e) known (compare.py header): GenMC counts a lock cycle as blocked; deadlock in -g with park on and with --park=off |
| OK* | data-structures/ms-queue RDWR=2 | (e) equals GenMC without spin-assume |
| (d) our timeout | lapor/N-reads-lock N=8, synthetic/barrier2 N=4, barrier3 N=4, fib_bench0/0r/1, lastzero0/1 N=15 | speed (GenMC: 0.5-12 s each).  With `--timeout 600`: barrier3 N=4 OK (576); N-reads-lock N=8 still times out (GenMC 40320 in 2.5 s; N=7, 5040, is OK), a throughput gap to log, not a parity miss.  fib_bench/lastzero are the known big ones (TI-15 note, gate 43) |
| (d) our timeout | saver/spin-2cas-join2 (also at 600 s; GenMC 43 in 0.04 s) | same cause as spin-2cas-se (P1) |
| (d) compile fail | 20: wrong/lkmm (9, no lkmm.h), GenMC-only APIs in an included file that compare's one-level filter misses (ms-queue-dynamic, treiber-stack-dynamic: `__VERIFIER_hp_*`, `__VERIFIER_helping_CAS`; ttaslock-opt, loop-undef), c11-threads (`mtx_t`), lapor coarse-bst/fine-bst x2 each (`remove` clashes with stdio), fine-htable x2 (link: `inline free_node`) | harness, not model |
| GenMC timeout (120 s) | big1 x5, big2 x5, coarse-htable x2, barrier2 N=5, weak-cas-treiber, spin-cas-res-invalid, spin-fai-fail, lamport-deadlock(-safe), weard active-parent/cas-retry-cut/relaxed-reader-cut | not compared |
| GenMC failed | 76: wrong/fs 26, wrong/lkmm 7, wrong/saver help-annot 2 (GenMC-only API), 34 GenMC errors compare.py does not parse (see "Hidden verdicts"), correct 7 (lapor lb-induces-wb, time_var_mutex, litmus psc-base-notin-ar: GenMC "unknown external function __VERIFIER_assume"; qrcu, commits: compile errors; pgsql, join-chain-cut: GenMC bad_alloc) | not compared by compare.py |

Random programs (step 3): generators from earlier rounds exist (not in the
repo: `~/mc/scratchpad-backup/ (outside the repo)/review3/runtime/gen/gen.py` atomic and sync modes,
`~/mc/scratchpad-backup/ (outside the repo)/review/trust/genspin.py`); copies in `logs/parity/gen/`.
400 programs (200 atomics/RMW/CAS, 100 mutex/trylock, 100 spin loops and
mutexes): **399 OK, 1 DIFF** (g702_004, P3).

### Hidden verdicts: GenMC errors compare.py does not parse
compare.py's `ERROR_RE` matches only "Error detected|Safety violation|Assertion
violation|Non-atomic race", so GenMC's other `Error:` lines (freed or
unallocated memory, uninitialized read, invalid join/unlock, mixed-size,
allocation) make the test a SKIP ("genmc failed").  The 34 such wrong/ runs
were checked by hand (`run-genmc-errors.sh`, `genmc-errors.log`):
- 18: -g also reports a bug (segfault for NULL or unallocated addresses and
  invalid join tids, a race in norev-replay and access-freed3, a deadlock
  for diff-thread-unlock and join-invalid-tid2, an assertion for
  mixed-size-load).
- 16: no bug in -g: use after free (access-freed x2, access-freed2 x2,
  free-struct, stack-freed, stack-freed2), uninitialized reads (stack-uninit,
  stack-uninit2, uninit-multi-writer-nohb x2, uninit-partial-write), access
  to memory whose malloc is not hb-before it (malloc-not-hb2 x2), allocation
  failure (alloc-oom, alloc-oom-huge-align).  C11Tester is not a
  memory-safety checker, but see P5 for the uninitialized atomic read,
  which genmc-mode.md §5.4 lists as an error event.
- Not compared: wrong/fs (26, GenMC's file-system model) and wrong/lkmm
  (7 more, need `-lkmm`), wrong/saver/help-annot (GenMC-only API).

## Real mismatches and reproducers

### P1 (a), ours (FIXED, TI-40, plugin llvm21 28ad36f): CDSPass misses a spin loop whose header phi comes through a struct phi of two CASes
`saver/spin-2cas-se`: GenMC 1 complete + 2 blocked; -g 0 complete and 1
execution cut off at the event bound ("exploration is incomplete").  The
loop has a CAS on each of two paths; clang merges the `{i32, i1}` results
in a phi and the header phi takes `extractvalue` of it.  The pass emits no
`cds_spin_*` calls for thread_1, so the 17-writing path loops forever,
thread 2's store never runs, and nothing revisits.  Same family:
`saver/spin-2cas-join2` (GenMC 43 in 0.04 s; -g > 600 s).  Not silent (the
INCOMPLETE warning), but a lost complete execution.
- Repro: `logs/parity/repro/spin-2cas-se.c` (= the GenMC test).
  `C11TESTER='-g -M genmc'` gives complete 0, blocked 1, "cut off by the
  event bound: 1".
- Suggested **TI-40**: "CDSPass spin detection does not follow
  extractvalue(phi of CAS result structs) to the loop's CASes
  (areBlockPHIsRelatedToLoopCASs parity); saver/spin-2cas-se loses its
  complete execution, spin-2cas-join2 times out."

### P2 (c), GenMC's: `atomic_signal_fence` treated as a thread fence
`data-structures/qspinlock` N=2: -g reports a data race on `shared` (two
writers in the critical section); GenMC none.  The test's
`smp_cond_load_acquire` is a relaxed load followed by `barrier()` =
`atomic_signal_fence(acq_rel)`.  In C11/RC11 a signal fence orders nothing
between threads, so the lock does not synchronize and the race is real
under the model; GenMC's `Interpreter::visitFenceInst` ignores the fence's
syncscope and makes it a thread fence.
- Repro: `logs/parity/repro/sigfence-mp.c` (MP with signal fences): GenMC
  no error, -g `[BUG] Data race`; with thread fences -g is clean too.
- Suggested: no TI for the runtime; document as a model difference in
  genmc-mode.md (GenMC: signal fences are thread fences), and have
  compare.py tolerate it (e.g. an OK-expected list).

### P3 (b), documented: a failed trylock does not synchronize
Random sync program g702_004: -g 473 rf-classes, GenMC 459 (same value
outcomes).  Reduced to 3 threads: `logs/parity/repro/trylock-fail-sync.c`
(17 vs 16, same with `--park=off`).  The extra class: t2's trylock fails
reading t0's lock, and t2's later load of x reads 0 although main stored 2
before its unlock, which t0's lock read.  GenMC's failed trylock is an
acquire read of t0's lock RMW (release sequence of main's unlock) so the
outcome is incoherent there.  genmc-mode.md lists this under "Known
differences, none seen in those programs"; now seen (1 of 100 random sync
programs).  POSIX and C++ give a failed try_lock no synchronization, so -g
is the more permissive and arguably right one.
- Suggested: no fix; update the doc sentence ("seen in random programs:
  g702_004") and, if exact parity is wanted, a TI for an option making a
  failed trylock an acquire read of the holder's lock.

### P4 (c), harness: dead racy reads are optimized away (FIXED, TI-41: compare.py OK-O0)
All 8 `wrong/racy` DIFFs (MP+rel+rlx, MP+relf+rlx, MP+rels+rlx,
MP+rlx+acq, MP+rlx+acqf, MP+rlx+rlx x2, r+w): GenMC reports the race, -g
does not, because `r_x = x` is unused and clang -O1 deletes it before
CDSPass (thread_2's IR has only the load of y).  With `volatile int r_x`
-g reports the race.  Not a model difference.
- Repro: `logs/parity/repro/racy-deadread.c`.
- Suggested **TI-41** (harness): compare.py should keep plain reads
  (compile wrong/racy at -O0 for both, or mark such tests expected), else
  these 8 stay as permanent DIFFs.  Same TI: match GenMC's `Error: ...`
  lines in `ERROR_RE` (34 wrong/ runs are SKIPs today, see "Hidden
  verdicts"), and run the cwd fix below by default.  Worth noting for users: -g only sees
  races on accesses that survive the optimizer.

### P5 (c), ours (minor): checks GenMC makes that -g does not (FIXED, TI-42: barrier re-init, uninitialized heap atomic reads in -g)
- Barrier re-init: `wrong/barriers/multiple-inits`; repro
  `logs/parity/repro/barrier-reinit.c` (init 2, then init 1 in another
  thread): GenMC "pthread_barrier_init() called on an already initialized
  barrier!", -g no bug.
- Uninitialized atomic read of heap memory (`uninit-multi-writer-nohb`):
  repro `logs/parity/repro/uninit-atomic.c`: GenMC "Attempt to read from
  uninitialized memory!"; -g explores 3 executions, one reading the
  allocation's implicit 0 (`T0.-1 Wna val=0`), no bug.  genmc-mode.md §5.4
  names "uninitialized load" as an error event, so either the doc or the
  runtime is wrong for heap memory.
- Suggested **TI-42**: "-g does not report reads of uninitialized heap
  memory (reads the allocation's 0) or re-init of a barrier; GenMC does."
  Use-after-free and malloc-not-hb are out of scope (document).

### P6 (c), out of scope: `aligned_alloc(3, 9)` (TI-42: checked in threaded programs; this test stays a DIFF)
`wrong/infr/alloc-invalid-align`: single-threaded; GenMC rejects the
alignment, -g never enters the checker.  Document only.

## Harness notes
- Run compare.py with the GenMC root as the current directory: the
  `args.rc11.mo.in` files give `-I./tests/...` relative to it.  From
  wt-next, qspinlock, mcs_spinlock, seqlock and seqlock-atomic were SKIPs
  (first, aborted run: `logs/parity/full-aborted-cwd-wtnext.log`).  Set
  `GENMC=` since the checkout is a worktree under benchmarks/ (TI-15 note).
- compare.py drops the GenMC options in `args.rc11.mo.in` (before the `|`:
  `-unroll=3`, `-lapor`, `-lkmm`, ...).  qspinlock's count is unaffected
  (GenMC gives 6 with and without -unroll=3).
- compare.py's include scan (`supported`) only follows includes of the
  variant file, so GenMC-only APIs one level further down become compile
  FAILs rather than "unsupported".

## Commands
```
S=/tmp/claude-1000/<session>/scratchpad/parity      # any scratch dir
ulimit -v 8000000
export TMPDIR=$S/tmp GENMC=/home/bdemsky/mc/ref/genmc/build/bin/genmc \
       CDSPASS_PLUGIN=/home/bdemsky/mc/benchmarks/lib-next/libCDSPass.so
cd /home/bdemsky/mc/ref/genmc
# corpus (51 min at -j 4)
timeout -s KILL 9000 python3 /home/bdemsky/mc/benchmarks/wt-next/test/trust/compare.py \
  -j 4 --timeout 120 --tmp $S/tmp tests/correct tests/wrong
# random programs (generate first: cd logs/parity/gen;
#   python3 gen.py 701 200 atomic atomic; python3 gen.py 702 100 sync sync;
#   python3 genspin.py 7000 7100 spin)
timeout -s KILL 3600 python3 .../compare.py -j 4 --timeout 60 --tmp $S/tmp \
  $P/gen/atomic/*.c $P/gen/sync/*.c $P/gen/spin/*.c        # P=benchmarks/logs/parity
# our timeouts with a longer cap
timeout -s KILL 1500 python3 .../compare.py -j 3 --timeout 600 --tmp $S/tmp \
  tests/correct/synthetic/barrier3 tests/correct/saver/spin-2cas-join2 tests/correct/lapor/N-reads-lock
```
Scripts: `logs/parity/run-full.sh`, `run-random.sh`, `run-long.sh`,
`run-genmc-errors.sh`; outputs `full.log`, `random.log`, `long.log`,
`genmc-errors.log`.  A reproducer runs as
`clang-21 -O1 -g -fpass-plugin=$CDSPASS_PLUGIN -I wt-next/test/trust/shim
-include wt-next/test/trust/shim/genmc.h -I wt-next/include F.c -L lib-next
-lmodel -lpthread` then `LD_LIBRARY_PATH=lib-next C11TESTER='-g -M genmc' ./a.out`,
and `genmc -rc11 -disable-mm-detector --disable-estimation --disable-sr
--disable-ipr --disable-bam --disable-helper -- F.c`.
