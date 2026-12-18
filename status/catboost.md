# L7 CatBoost (catboost/catboost) — bring-up status

* Pinned SHA: `ad1bcdcf6b4cfb4ffa65410df2bf868905c10d62` (shallow fetch) in `src/catboost`.
* Top atomic files (CSV `top_atomic_files`): `util/thread/lfqueue.h` (TLockFreeQueue),
  `library/cpp/threading/future/core/future-inl.h` (TFuture/TPromise state),
  `library/cpp/threading/chunk_queue/queue.h` (TOneOneQueue, TManyOneQueue, TManyManyQueue and the
  Relaxed variants). All three are Yandex `util/`/`library/` code shared with other Yandex projects.
* Tools: lib-next (libmodel c11tester 0617f6d, CDSPass c11tester-llvm 2887a9e), checked with ldd at
  every run (`libmodel.so => /home/bdemsky/mc/benchmarks/lib-next/libmodel.so`).
* Status 2026-12-09: **native and instrumented builds OK** for the test targets; 18 workloads ×
  1000 randomized executions, **0 reports**. One tool problem (T1, output lost after a re-exec) with
  repro and a workaround.

## Build

Scripts in `scripts/catboost/`. Only the targets the tests need (~450 of the tree's build steps; no
`catboost/` ML code). Builds are rerunnable (`build.sh` configures once per build dir).
```
bash scripts/catboost/reduce_sizes.sh          # size reductions, see below (restores files first)
bin/dk env JOBS=6 scripts/catboost/build.sh native util-thread-ut c11-future-ut c11-chunk_queue-ut c11-chunk_queue-bench
bin/dk env JOBS=6 scripts/catboost/build.sh c11    util-thread-ut c11-future-ut c11-chunk_queue-ut c11-chunk_queue-bench
```
(tonight's builds used JOBS=1 for c11 because the ClickHouse build used the other 6 job slots.)
`build.sh c11` sets `C11TESTER_DIR=lib-next`, `CDSPASS_PLUGIN=lib-next/libCDSPass.so` unless set.
Build dirs `src/catboost/build-native` (400 MB), `build-c11` (453 MB). Logs `scripts/catboost/logs/build-*.txt`.

Toolchain and what had to be overridden (official build: `build/build_native.py` + conan +
`build/toolchains/clang.toolchain`, bundled libc++ in `contrib/libs/cxxsupp`):
* compilers given directly to CMake (`clang-21`/`clang++-21` native, `bin/cc`/`bin/c++` c11) instead
  of the toolchain file (which wants plain `clang` and `-fuse-ld=lld`); GNU ld.
* `--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15` (crt/libgcc; the image's gcc-16 has no dev files).
* `CMAKE_{C,CXX}_STANDARD_LIBRARIES="-lc -lm"` (as in clang.toolchain; catboost links `-nodefaultlibs`).
* the bundled libc++/libc++abi (`contrib/libs/cxxsupp`) is **kept** and is instrumented in the c11 build.
* no conan: ragel 6.10 built from source into `deps/ragel` and copied to `build-*/bin/ragel`; the
  `openssl::openssl` target (conan) mapped to the system OpenSSL by
  `scripts/catboost/project-include.cmake` (`CMAKE_PROJECT_INCLUDE`).
* numpy + cython for configure-time `find_package(Python3 NumPy)`: `pip --target deps/pylib-catboost`
  (`python3-venv` is not in the image), `PYTHONPATH` set by `build.sh`.
* `CUSTOM_ALLOCATORS=OFF`: system malloc instead of tcmalloc/lfalloc.
* source edits (idempotent, in `build.sh`): `CMakeLists.linux-x86_64.txt` comments out
  `add_subdirectory(catboost)` (its jvm/spark packages need Java + SWIG at configure time) and includes
  `scripts/catboost/c11-targets.cmake`, which defines the test executables the open-source CMake tree
  does not export (`c11-future-ut`: future_mt_ut/future_ut/async_ut.cpp; `c11-chunk_queue-ut`:
  queue_ut.cpp; `c11-chunk_queue-bench`: chunk_queue/benchmark/queue_benchmark.cpp), with the same link
  pattern as the generated `util-thread-ut` target. `util-thread-ut` (lfqueue_ut.cpp etc.) is a
  generated target of the tree.

Instrumentation exceptions: **none** (no `C11TESTER_PLAIN_SKIP`/`C11TESTER_NATIVE`). The plugin
compiled every file (contrib, libc++, util, library) without problems.

## Workload (protocol option (a); sizes reduced)

Size reductions, counts only (`scripts/catboost/reduce_sizes.sh`, diff `reduce_sizes.diff`):
* `util/thread/lfqueue_ut.cpp` DequeueAllRunner: 4 threads × 10000 enqueues → 2 × 4.
* `util/thread/lfstack_ut.cpp` (lfstack.h, 6th file, same binary): 4+3 threads × 100000 → 2+2 × 4;
  TMultiThreadTester 10 threads × 100000 → 2 × 4.
* `library/cpp/threading/future/future_mt_ut.cpp` RunWaitTest: pool 8 → 3 threads, 1..4 promises → 1..2,
  65536 rounds → 2.
* `chunk_queue/benchmark/queue_benchmark.cpp`: producers/consumers 4/8/16 → 2, elements 4096/16384 → 8/16.

Components and tests:
* lfqueue.h — `util-thread-ut +TLockFreeQueueTests::TestDequeueAll{SingleConsumer,MultipleConsumers}`
  (TThreadPool producers + consumers, `DequeueAll`) and the whole suite: option (a).
* future-inl.h — `c11-future-ut +TFutureMultiThreadedTest` (WaitAll/WaitAny/WaitExceptionOrAll racing
  SetValue/SetException against subscribers, with the test's own relaxed barrier), `+Async` (futures
  completed on a thread pool), and the whole binary (`TFutureTest` is single-threaded): option (a).
* chunk_queue/queue.h — the only unit test (`queue_ut.cpp`) is **single-threaded** (run once as a
  control, `cq-ut`). The concurrent use of the queues is exercised only by the project's own MPMC
  benchmark `chunk_queue/benchmark/queue_benchmark.cpp` (producer/consumer threads, std::barrier),
  run with `--benchmark_min_time=1x` and one `--benchmark_filter` case per run. This is the closest
  thing to option (a) (an existing multi-threaded stress workload, sizes reduced), but it is a
  benchmark without assertions: only crashes, deadlocks and data races can show up. A test with
  assertions for chunk_queue would need option (b).

Runs: `scripts/catboost/runs.sh TAG EXECS` (one `run.sh` call per workload, native baseline first,
logs `scripts/catboost/logs/runs/TAG/`). `run.sh c11 N TIMEOUT BIN ARGS` = `C11TESTER="-v1 -xN"`,
`LD_LIBRARY_PATH=lib-next`, 16 GB container cap, `NOASLR=1` → `setarch -R` (needed for the benchmark
binary, T1).

## Results (2026-12-09, `logs/runs/r1000/`, 1000 executions each)

| workload | native s/run | c11 s/1000 execs | ms/exec | result |
|---|---|---|---|---|
| lfq-single (TestDequeueAllSingleConsumer) | 0.027 | 28.3 | 28 | 1000 complete, 0 reports |
| lfq-multi (TestDequeueAllMultipleConsumers) | 0.031 | 38.1 | 38 | 1000 complete, 0 reports |
| lfq-all (TLockFreeQueueTests) | 0.022 | 60.8 | 61 | 1000 complete, 0 reports |
| lfstack-all (TLockFreeStackTests) | 0.038 | 56.7 | 57 | 1000 complete, 0 reports |
| future-mt (TFutureMultiThreadedTest) | 0.096 | 60.6 | 61 | 1000 complete, 0 reports |
| future-async (Async) | 0.009 | 18.4 | 18 | 1000 complete, 0 reports |
| future-all (whole c11-future-ut, 50 tests) | 0.092 | 116.4 | 116 | 1000 complete, 0 reports |
| cq-ut (queue_ut.cpp, single-threaded control) | 0.017 | 20.2 | 20 | 1000 complete, 0 reports |
| cqb TOneOneQueue/1/1/8 | 0.034 | 61.7 | 62 | 1000 complete, 0 reports |
| cqb TManyOneQueue_4/2/1/8 | 0.025 | 62.9 | 63 | 1000 complete, 0 reports |
| cqb TManyOneQueue_16/2/1/8 | 0.028 | 63.2 | 63 | 1000 complete, 0 reports |
| cqb TRelaxedManyOneQueue/2/1/8 | 0.017 | 70.1 | 70 | 1000 complete, 0 reports |
| cqb TManyManyQueue/2/2/8 | 0.049 | 96.7 | 97 | 1000 complete, 0 reports |
| cqb TRelaxedManyManyQueue/2/2/8 | 0.062 | 97.7 | 98 | 1000 complete, 0 reports |
| cqb TOneOneQueue_String/1/1/8 | 0.021 | 64.9 | 65 | 1000 complete, 0 reports |
| cqb TManyManyQueue_String/2/2/8 | 0.019 | 104.5 | 104 | 1000 complete, 0 reports |
| cqb TRelaxedManyManyQueue_String/2/2/8 | 0.067 | 95.0 | 95 | 1000 complete, 0 reports |
| lfqb TLockFreeQueue/2/2/8 (benchmark) | 0.055 | 106.9 | 107 | 1000 complete, 0 reports |

Native times are whole-process wall times inside the container (the tests themselves take
microseconds to milliseconds); c11 time includes model start-up. All unit tests pass in every
execution (`[DONE] ok: N` 1000/1000). Instrumentation confirmed in the objects (e.g. lfqueue_ut.cpp.o:
527 `cds_atomic_load64`, 335 `cds_atomic_fetch_sub64`, 44 `cds_atomic_compare_exchange64` calls).

**Findings: none** (no data race, assertion failure, crash or deadlock in 18 000 executions).

## Tool problems

* **T1 (new): output and summary lost after a re-exec.** Google Benchmark's `main` calls
  `MaybeReenterWithoutASLR`: if ASLR is on it sets `personality(ADDR_NO_RANDOMIZE)`, forks a child
  that execs the binary with a test argument and writes one byte to a pipe, waits for it, then
  `execv`s itself. Under C11Tester the re-executed image runs (its stderr is visible) but none of the
  executions' stdout and no "Model-checking complete" summary are printed; exit status 0. Without the
  fork+pipe child (plain self-exec) output is fine. Workaround: run under `setarch -R` (no re-exec).
  Repro (`scripts/catboost/repro/reexec2.cc`):
  ```
  cd scripts/catboost/repro
  B=/home/bdemsky/mc/benchmarks
  $B/bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so c++ --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -g reexec2.cc -o reexec2
  $B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x2" ./reexec2              # banner + stderr line only
  $B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x2" setarch -R ./reexec2   # outputs + summary
  ```
  (natively it prints `stdout: v=1`). `reexec.cc` (self-exec without the child) works.
  **Fixed in lib-next 21f8ee0** (checked 2026-12-09 evening: `reexec2` prints both executions and the
  summary without `setarch -R`); the results above were taken with the older lib-next and `setarch -R`.

## What remains

* chunk_queue has no multi-threaded unit test: the benchmark has no assertions; a harness with
  assertions would be option (b) (2–3 threads, the queue's documented FIFO-per-producer / no-loss
  contract from queue.h).
* Larger sizes (e.g. 3 threads, more elements) and more executions if budget allows; `-g` not tried.
* If T1 is fixed, rerun the benchmark cases without `setarch -R`.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T1 (output lost after Google Benchmark's re-exec): **FIXED (6919b54)**: `repro/reexec2.cc` with ASLR on re-execs and prints both executions' stdout and the summary; `setarch -R` is no longer needed.
