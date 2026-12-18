# M8 Halide (halide/Halide) — bring-up status

* Pinned SHA: `131e0b23ec2c94e53ec049d55c5b498dc61b3307` (shallow) in `src/halide` (reports version 23).
* Targets: `runtime/runtime_atomics.h` (wrappers), `synchronization_common.h` (word_lock and the
  parking lot), `thread_pool_common.h` (thread pool). All three are in the Halide runtime, which is
  compiled to LLVM IR and linked into every generated pipeline.
* Status: **builds and runs**, with an instrumented runtime, on existing AOT generator tests.
  Two of the runs ended with every thread blocked partway through (F1); F1 was a tool bug,
  fixed and gone in the 2026-12-09 rerun (section at the end).

## Can C11Tester instrument the runtime? Yes, with no Halide source changes
* Halide's CMake compiles each runtime module with
  `${CMAKE_C_COMPILER_LAUNCHER} $<TARGET_FILE:clang> -O3 -ffreestanding … -emit-llvm -S`, then
  `llvm-as` + `binary2cpp`, and embeds the result in libHalide. The launcher hook
  `scripts/halide/rtlaunch.sh` (as `-DCMAKE_C_COMPILER_LAUNCHER`) rewrites only the
  `x86_64-unknown-unknown-unknown` (64-bit) runtime compiles to `clang-21 -Xclang -load … -fpass-plugin=libCDSPass.so`.
  They must use clang-21 because the plugin is built for LLVM 21, while Halide itself uses LLVM 22.
  LLVM 22's `llvm-as` reads clang-21's `.ll` without complaint.
* Probe (`scripts/halide/rt_instrument_probe.sh posix_threads`): of the 96 native atomic
  instructions in the freestanding `posix_threads` module (word_lock, parking lot, thread pool),
  all 96 are replaced. The module ends up with 410 `cds_*` calls (atomics, plain accesses, func entry/exit).
  The runtime's pthread calls (`pthread_create/join`, `pthread_mutex_*`, `pthread_cond_*`)
  bind to libmodel at link time. `pthread_mutex_destroy` is used but not intercepted (brpc T2).
* Generator outputs (`libX.a` + `libX.runtime.a`) then contain the instrumented runtime.
  Runtime helpers inlined into the pipeline code also carry `cds_load*` calls. The
  Halide-generated loop bodies themselves are compiled by Halide's own LLVM and are *not*
  instrumented (no race checking on pipeline buffers), which is fine for these targets.
* Linking such an archive without libmodel fails (`undefined reference to cds_load64`), so the
  CMake-built aottest binaries in build-c11 don't link. I compile and link Halide's own
  `*_aottest.cpp` with `bin/c++` instead (`scripts/halide/build_aot_c11.sh`, same flags as CMake).

## Build
```
# container has only LLVM 21; Halide at this SHA hard-requires LLVM >= 22 (LLVM_Headers.h #error,
# CMake find_package(Halide_LLVM 22...99)). Vendored the official release:
#   deps/llvm-22/LLVM-22.1.2-Linux-X64 (from github.com/llvm/llvm-project releases)
# Proper fix: apt packages llvm-22-dev libclang-22-dev clang-22 (all in Ubuntu 26.04 universe).
bin/dk scripts/halide/build.sh native test/generator/generator_aot_{thread_pool_lost_wakeup,thread_pool_empty_tasks,thread_pool_keep_awake,async_parallel,variable_num_threads}
bin/dk scripts/halide/build.sh c11    (same targets; the 5 final links fail as explained, the libraries are what is needed)
bin/dk scripts/halide/build_aot_c11.sh thread_pool_lost_wakeup thread_pool_empty_tasks thread_pool_keep_awake async_parallel variable_num_threads
```
`build.sh`: clang-21, `--gcc-install-dir=…/gcc/15` (container gcc-16 without libstdc++-16-dev,
see brpc.md), Release, static LLVM 22, `-DHalide_WASM_BACKEND=OFF -DWITH_SERIALIZATION=OFF`
(flatbuffers not in the image) `-DWITH_PYTHON_BINDINGS=OFF -DWITH_TUTORIALS=OFF -DWITH_DOCS=OFF -DWITH_UTILS=OFF`.
Each tree builds in about 1 min of wall time for these targets. No PLAIN_SKIP/NATIVE exceptions.
Runs use `scripts/halide/dkm` (bin/dk plus a 16 GB memory cap).

## Workload (option (a): Halide's own AOT tests in `test/generator`, group `multithreaded`)
Size reduction: `thread_pool_lost_wakeup_aottest.cpp` `kTrials` 2000 → 3 (`scripts/halide/reduce_sizes.diff`).
The 2000-trial result below was run before the reduction.

| test | execs | instr. s/exec | native s/run | result |
|---|---|---|---|---|
| thread_pool_empty_tasks | 500 | 0.005 | 0.004 | 500 Success, no reports |
| thread_pool_lost_wakeup (3 trials) | 500 | 0.046 | (0.28 for 2000 trials) | 500 Success; 151 executions flagged "Deadlock detected" *after* main returned: idle pool workers parked at exit, tool false positive T5 |
| thread_pool_lost_wakeup (2000 trials, unmodified) | 1 | — | 0.28 | **Deadlock detected partway through (F1)**, no output |
| thread_pool_keep_awake (unmodified) | 1 | 0.4 | 0.69 | **Deadlock detected partway through (F1)**, no output. A 10-execution run hit the 300 s timeout |
| async_parallel (unmodified) | 1 | — | 0.61 | the test's watchdog (`sleep_for(100ms)`, "no progress" → `_Exit(1)`) fires at once because sleeps take no time under the model. The process exits without C11Tester's summary, after 2 race reports in the watchdog's reads of other threads' `thread_local last_call` (async_parallel_aottest.cpp:25/27 vs the `sleeper` writes). Not usable as is |
| variable_num_threads (unmodified) | 1 | >300 | 0.69 | timed out. It loops 1000 times, and the thread-count ramp depends on the loop index, so a pure size reduction does not keep what it tests |

Logs: `scripts/halide/logs/`.

## Findings (as reported, unclassified)
* **F1** (unresolved; possibly a real C11-memory-model lost wakeup in the runtime's parking
  lot / word_lock / thread pool, or a modelling artefact): in randomized mode, the unmodified
  `thread_pool_lost_wakeup` and `thread_pool_keep_awake` reach a state where every model
  thread, main included, is blocked in `pthread_cond_wait` inside the runtime's parker. The
  trace dump (`logs/deadlock_summary_lost_wakeup.txt`, `logs/deadlock_summary_keep_awake.txt`)
  shows the last action of every thread is a `wait`. In lost_wakeup, main re-waits 5 times on a
  cond (`…A00`) that no thread ever signals, while the trial's owner thread runs about 8k more
  actions and finishes. Native runs always pass. To reproduce, restore `kTrials = 2000`
  (`git -C src/halide checkout test/generator/thread_pool_lost_wakeup_aottest.cpp`), run
  `bin/dk scripts/halide/build_aot_c11.sh thread_pool_lost_wakeup`, then
  `C11TESTER="-v1 -x1" scripts/halide/dkm bin/thread_pool_lost_wakeup` (in scripts/halide).
  For keep_awake: `C11TESTER="-v1 -x1" scripts/halide/dkm bin/thread_pool_keep_awake`. I did not
  diagnose it further (protocol). The next step is to see whether a relaxed
  load in word_lock/parking-lot read a stale value in the trace.
* async_parallel race reports are inside the test's watchdog. They only show up because the
  watchdog thinks the program hung (T6).

## Tool problems (C11Tester)
* **T5 false "Deadlock detected" at normal exit**: a thread blocked in `pthread_cond_wait`
  (idle pool worker) when main returns gets the execution flagged buggy. Repro
  `scripts/brpc/repro/idle_exit.c`: 9/10 executions flagged; natively exits 0. This affects every
  thread-pool program (Halide, likely many others).
* **T6 time does not pass**: `sleep_for` and timeouts are yields, so watchdog/timeout-based tests
  (`async_parallel`, and lost_wakeup's `kHangTimeout`) misfire. This is the expected model
  behaviour, but it rules those tests out.
* `pthread_mutex_destroy` not intercepted (see brpc T2). It didn't cause a visible failure here.

## What remains
* Classify F1 (inspect the trace, try `-x` with a smaller trial count at which it still shows).
* The thread pool is also reachable through JIT correctness tests, but that would run the whole
  Halide compiler under the model. AOT is the right tier.

## Rerun 2026-12-09 (tool e142e53)
Tool: c11tester e142e53 (includes 50d7da7 free/realloc forget, 4f58438/93bbe49 condvar waiter +
getopt, e142e53 converted plain stores get their thread's clock vector) and the current CDSPass
(stores to fields of escaping stack objects are now instrumented). F1 triage:
`status/halide-F1-triage.md`.

### Rebuild
```
# force regeneration of every runtime IR module (ninja does not track the plugin)
rm -f src/halide/build-c11/src/runtime/initmod.*.ll src/halide/build-c11/src/runtime/initmod.*.bc
cd src/halide/build-c11 && bin/dk ninja -j2 test/generator/lib{thread_pool_lost_wakeup,thread_pool_empty_tasks,thread_pool_keep_awake,async_parallel,variable_num_threads}{,.runtime}.a
bin/dk scripts/halide/build_aot_c11.sh thread_pool_lost_wakeup thread_pool_empty_tasks thread_pool_keep_awake async_parallel variable_num_threads
NS="2000 400 200 100 40" bin/dk scripts/halide/build_rerun.sh   # lost_wakeup at other kTrials + keep_awake_small
```
`initmod.posix_threads_64.ll` now has 467 `cds_*` calls (410 before); 154 are `cds_store*`, including
`parking_control::park`'s `queue_data` stores that were missing (F1 defect A).
`build-c11fix` (triage tree, worktree pass `wt-halide-llvm`) was not rebuilt: it is superseded by
build-c11 with the merged pass and is no longer used.

New size-reduced workload (option (a), sizes only): `keep_awake_small` =
`thread_pool_keep_awake_aottest.cpp` with loop counts 300→10, 20 rounds→2, 50→5, 40→3, 100→10
(`scripts/halide/keep_awake_small.diff`), run with `HL_NUM_THREADS=4` (default pool size is the
core count, 24). The set_num_threads list {1,2,4,1,8,3,16,2,0,5} is unchanged.

### Tool problem found while rerunning: T7 PID 1 abort (workaround applied)
Every run started directly as the container's command (`scripts/halide/dkm bin/X`, also `bin/dk X`)
now aborts at once: `C11Tester: execution process 7 exited with status 1; run aborted`. Cause:
`snapshot.cc` (5439a72) makes each forked execution `_Exit(1)` if `getppid() == 1` (parent-death
check), which is always true when the model process is PID 1. Workaround: `dkm` now passes
`--init` (tini is PID 1). Repro: `scripts/halide/repro/pid1.sh`. bin/dk has the same problem for
any program run as `bin/dk PROG` (not via `bash -c '...; :'`). Not fixed (tool).

### Results (`scripts/halide/run_rerun.sh NAME EXECS TIMEOUT BIN`, logs `scripts/halide/logs/r1209-*.txt`)
| test | execs | s/exec | result | vs previous |
|---|---|---|---|---|
| thread_pool_empty_tasks | 500 | 0.005 | 500 bug-free, no reports | unchanged |
| thread_pool_lost_wakeup (kTrials 3) | 500 | 0.047 | 500 bug-free, no reports | **T5 false "Deadlock detected" at exit gone** (151/500 before; fixed by main's-exit handling, c3e6b2e) |
| lost_wakeup kTrials 40 | 20 | 5.5 | 20 bug-free | F1 gone (20/20 deadlock with stock tool in triage) |
| lost_wakeup kTrials 100 | 1 | 79 | bug-free | new size point |
| lost_wakeup kTrials 200 | 1 | 662 | bug-free | new size point |
| lost_wakeup kTrials 400 | 1 | >900 | timeout, no report before it | — |
| lost_wakeup kTrials 2000 (unmodified) | 1 | >1200 | timeout, no report before it | **F1 gone** (before: deadlock after ~14 trials). Not completable: see T8 |
| thread_pool_keep_awake (unmodified) | 1 | >1200 | timeout, no report before it | **F1 gone** (before: deadlock in 0.4 s) but not completable |
| keep_awake_small (HL_NUM_THREADS=4) | 21 (1+10+10) | 36–42 | 21 bug-free, no reports | new workload |
| async_parallel (unmodified) | 1 | — | watchdog `_Exit(1)` (T6), 2 race reports at async_parallel_aottest.cpp:25/27 (`last_call::operator<` in `watchdog()`, :102) vs the sleeper's writes | unchanged |
| variable_num_threads (unmodified) | 1 | >300 | timeout | unchanged |

Native times as before (lost_wakeup 2000 trials 0.28 s, keep_awake 0.69 s).

### Findings
* F1: **gone** (both defects fixed in the merged tool). No new bug or race reports in the
  thread-pool tests. async_parallel's 2 watchdog races are unchanged (test artefact of T6).

### Tool problems
* T5 (false deadlock at exit): no longer seen in lost_wakeup (0/500).
* T7 PID 1 abort: new, above.
* **T8 per-execution cost grows superlinearly with execution length** (not a correctness bug):
  lost_wakeup at kTrials 3/40/100/200 takes 0.047/5.5/79/662 s per execution (≈ cubic in the
  trial count; native is linear, 0.28 s for 2000). So the unmodified lost_wakeup and keep_awake
  cannot finish one execution in 20 min. Repro: `scripts/halide/bin/lost_wakeup{40,100,200}`
  with `C11TESTER=-x1 scripts/halide/dkm bin/lost_wakeupN`.

### What remains
* Unmodified lost_wakeup/keep_awake need T8 fixed (or stay at the reduced sizes used above).

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T8 (superlinear cost per execution): **improved, still open** (TI-47). Existing `bin/lost_wakeupN` with LD_LIBRARY_PATH=lib-next, `-x1`: kTrials 40/100/200 = 0.39/1.45/5.7 s (was 5.5/79/662 s), about quadratic now. Unmodified `lost_wakeup2000` stops after 76 s with "out of memory for the model's snapshotted heap" under `ulimit -v 8000000`.
