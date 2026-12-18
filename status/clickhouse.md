# L8 ClickHouse (ClickHouse/ClickHouse) — bring-up status

* Pinned SHA: `d11d85f2e96daca4896872ceacabd9a63c03526c` (shallow fetch) in `src/clickhouse`;
  submodules with `contrib/update-submodules.sh --max-procs 8` (shallow; the script also deletes
  third-party CMake files, as the official build does). Source tree 14 GB.
* Top atomic files: the CSV column `top_atomic_files` (which §2.6 says to use) lists
  `src/Common/MemoryTracker.cpp`, `src/Processors/Formats/Impl/Parquet/ReadManager.cpp`,
  `src/Common/ProfileEventsCounters.cpp`; the §3.3 note (from the `detail_top_files` column) lists
  `SpillingHashJoin.cpp`, `ProfileEventsCounters.cpp`, `MemoryTracker.cpp`. The two lists differ in one
  file (ReadManager vs SpillingHashJoin); both are recorded, neither has a unit test (see below).
* Tools: lib-next (libmodel c11tester 0617f6d, CDSPass c11tester-llvm 2887a9e), checked with ldd at
  every run.
* Status 2026-12-09 evening (see the Rerun section first): both targets build native and
  instrumented with lib-next 21f8ee0/5a65185 and run; F1 unchanged; T1, T2 fixed; new T4
  (ClickHouse's thread-wrapper component mutex interposition, worked around) and T5 (thread names, tool).
* Earlier status 2026-12-09: narrow gtest target **builds native and instrumented** and runs: 7 workloads,
  1000–3000 executions each. Finding F1 (test assertion fails in 48.5% of executions). Two tool
  problems (T1 memcpy recursion — worked around; T2 libc++abi guard abort — 1.1% of one test).
  Totals: 7000 + 12000 executions. A second, dbms-level target (MemoryTracker/OvercommitTracker gtests) is building; see "In progress".

## Rerun 2026-12-09 evening (lib-next: libmodel 21f8ee0, CDSPass 5a65185)

Rebuilt from clean (`ninja -t clean` in build-c11, then `build.sh c11 c11_unit_tests_common`, then
`c11_unit_tests_dbms`, -j6). Changes to the build:
* `C11TESTER_NATIVE` exclusion for llvm-libc mem*/str* **dropped** (T1 fixed: memcpy_inline repro
  5/5 clean; everything is instrumented now).
* **New source override**: ClickHouse's thread-wrapper source: its pthread-wrapping macro 1 → 0 (exact file and macro in `scripts/clickhouse/build.sh`) (idempotent
  sed in `build.sh`; same setting ClickHouse uses for TSan builds). ClickHouse's thread-wrapper component defines
  `pthread_mutex_lock`/`pthread_mutex_unlock` in the executable and forwards to glibc's internal
  `__pthread_mutex_lock`, so every mutex in the program skipped libmodel (T4 below). Only the dbms
  binary links the thread-wrapper object; `c11_unit_tests_common` never contained the wrappers (checked with nm),
  so its results stay valid.

Results (`logs/runs/lib2-r1000/`, `lib2-r3000/`, `dbms2/`):

| workload | execs | c11 s total | ms/exec | result |
|---|---|---|---|---|
| MemoryTrackerParent.ParentAttachedConcurrentlyWithAlloc | 1000 | 17.9 | 18 | 0 reports |
| ProfileEvents.ChainAccountsPerThreadUserAndGlobal | 1000 | 25.5 | 26 | 0 reports |
| ProfileEvents.ChainAccountsWithPerCPUDisabled | 1000 | 24.2 | 24 | 0 reports |
| ProfileEvents.TraceProfileEventPublishedWhileIncrementing | 1000 | 23.6 | 24 | 0 reports |
| ProfileEvents.ParentAttachedConcurrentlyWithIncrement | 1000 | 22.3 | 22 | F1 in 494 |
| PerCPUMemory.ConcurrentAllocFreeAcrossThreadsDoesNotDrift | 1000 + 3000 | 25.1 + 68.1 | 23–25 | **0 aborts** (T2 fixed) |
| c11_unit_tests_common, all 18 tests | 1000 | 76.3 | 76 | F1 in 489 |
| dbms `MemoryTracker.*` (16 tests) | 200 | 88.3 | 441 | 200 complete, 0 reports, all pass |
| dbms `MemoryTrackerLargeAllocationTrace*` (14 tests) | 200 | 51.6 | 258 | `StopsFiringOnceTheBudgetIsSpent` fails 200/200 (T5, tool) |
| same, rerun with libmodel a54f9da (T5 fixed; `logs/runs/dbms3/`) | 200 | 55.0 | 275 | 200 complete, all 14 tests pass, 0 reports |
| dbms `OvercommitTracker.*` (17 tests) | 200 | 74.2 | 371 | 200 complete, 0 reports, all pass (native 44 s of real sleeps; virtual clock) |

Native: all 47 dbms-target tests pass (44.2 s, mostly the OvercommitTracker sleeps).

What happened to the coordinator's two questions (first chain run, old lib-next, wrappers on):
* `MemoryTracker.*` aborted in 200/200 (`ParentLimitFailureDoesNotReleaseOvercommitWaiters`:
  uncaught `DB::Exception: Memory limit exceeded`). With the new lib-next and the wrappers still on,
  the same test **hangs** instead (0 % CPU). gdb (`gdb -batch -ex "set follow-fork-mode child"` under
  `scripts/clickhouse/dkm`, interrupted with SIGINT) shows main at gtest_memory_tracker.cpp:254
  `query_selected.wait()` → `std::__assoc_sub_state::wait` → `std::mutex::lock` →
  **the thread-wrapper's `pthread_mutex_lock` (line 475)** → glibc `pthread_mutex_lock` blocking in the kernel.
  The future's mutex/condvar were never modelled, so the abort (old lib) and the hang (new lib) are
  both consequences of T4, not of the program. With the wrappers off: 200/200 pass, 0 reports. (The
  old abort was not reproduced again; its binary was replaced before it could be symbolized.)
* `MemoryTrackerLargeAllocationTrace*` ran into the 10800 s limit with 0 completed executions and
  ~20 race reports in the first execution (thread 1 vs a new thread 2 right at its start). The
  TraceCollector thread blocks in `read()` on its pipe and synchronizes with main through mutexes
  that went through the same ClickHouse's thread-wrapper component wrappers (T4); the old lib-next also did not model pipe
  `read`. With the new lib and wrappers off it finishes (258 ms/exec) and the race reports are gone;
  what remains is T5.

## Build

Scripts in `scripts/clickhouse/`. Never the whole project: only gtest targets defined in
`scripts/clickhouse/c11-targets.cmake` (included at the end of `src/CMakeLists.txt` by `build.sh`):
* `c11_unit_tests_common`: unmodified `src/Common/tests/gtest_memory_tracker_parent.cpp`,
  `gtest_profile_events.cpp`, `gtest_per_cpu_memory.cpp` (all three are part of `unit_tests_dbms`),
  linked only against `clickhouse_common_io` + googletest, with googletest's own `gmock_main.cc`
  (ClickHouse's `gtest_main.cpp` needs a global Context, i.e. dbms). 2849 build steps
  (unit_tests_dbms: 7892).
* `c11_unit_tests_dbms`: `gtest_main.cpp`, `gtest_global_context.cpp`, `gtest_memory_tracker.cpp`,
  `gtest_overcommit_tracker.cpp`, same libraries as `unit_tests_dbms` (dbms, functions, ...): 4218 steps.
```
bash scripts/clickhouse/reduce_sizes.sh                 # size reductions (restores files first)
bin/dk scripts/clickhouse/build.sh native c11_unit_tests_common    # JOBS=6 default
bin/dk scripts/clickhouse/build.sh c11    c11_unit_tests_common
bin/dk scripts/clickhouse/build.sh native c11_unit_tests_dbms
bin/dk scripts/clickhouse/build.sh c11    c11_unit_tests_dbms
```
Build dirs `src/clickhouse/build-native`, `build-c11` (RelWithDebInfo). Logs `scripts/clickhouse/logs/`.
Native common target: ~25 min at -j6 on the shared machine; instrumented: ~25 min.

Toolchain and what had to be overridden (ClickHouse pins clang >= 22, a hermetic sysroot toolchain
file, and its bundled libc++/libc++abi from `contrib/llvm-project`):
* `cmake/tools.cmake`: `CLANG_MINIMUM_VERSION 22` → 21 (idempotent sed in `build.sh`); clang-21
  compiled everything without source changes.
* `DISABLE_HERMETIC_BUILD=ON`: no `cmake/linux/toolchain-x86_64.cmake`/contrib sysroot (the native
  compiler path matched `.*clang.*` and would have selected it; the c11 wrapper path would not), so
  both builds use the image's glibc. `PreLoad.cmake` rejects any `CMAKE_*_FLAGS`/`CFLAGS`, so no
  `--gcc-install-dir` (not needed: ClickHouse links its own libc++).
* bundled libc++/libc++abi **kept** (built from contrib, instrumented in the c11 build); lld-21,
  llvm-ar-21 etc. found by name.
* `ENABLE_LIBRARIES=OFF` (optional contribs off), `ENABLE_JEMALLOC=OFF` (system malloc),
  `GLIBC_COMPATIBILITY=OFF`, `ENABLE_RUST=OFF`, `ENABLE_XRAY=OFF`, `WERROR=OFF`,
  `ENABLE_EMBEDDED_COMPILER=OFF`, `ENABLE_UTILS=OFF`, `COMPRESS_DEBUG_SECTIONS=OFF`,
  `COMPILER_CACHE=disabled` (no ccache in the image), `ENABLE_TESTS=ON`.

Instrumentation exceptions (c11 build) — **historical, dropped in the evening rerun** (T1 fixed):
* `C11TESTER_NATIVE=contrib/libllvmlibc-cmake/string/` (set by `build.sh`): ClickHouse's own
  `memcpy`/`memmove`/`memset`/`memcmp`/`memchr`/`strlen`/`memmem` (llvm-libc). Instrumented, `memcpy`
  recursed infinitely (tool problem T1). These files contain no synchronization except a relaxed
  load/store of the lazily chosen `memcpy` implementation pointer (no spinning). Consequence: plain
  accesses done inside these functions are not race-checked.
* No `C11TESTER_PLAIN_SKIP`.

## Workload (protocol option (a); sizes reduced)

Size reductions, counts only (`scripts/clickhouse/reduce_sizes.sh`, diff `reduce_sizes.diff`):
`gtest_profile_events.cpp` ChainAccounts*: 16 threads × 100000 increments → 2 × 4;
`gtest_per_cpu_memory.cpp` ConcurrentAllocFreeAcrossThreadsDoesNotDrift: 8 threads × 128 → 2 × 4.
The other tests already use one extra thread.

Components: MemoryTracker (MemoryTracker.cpp, with its per-CPU and parent hierarchy) and
ProfileEvents::Counters (ProfileEventsCounters.cpp). The multi-threaded tests are
`MemoryTrackerParent.ParentAttachedConcurrentlyWithAlloc`,
`ProfileEvents.{ChainAccountsPerThreadUserAndGlobal, ChainAccountsWithPerCPUDisabled,
TraceProfileEventPublishedWhileIncrementing, ParentAttachedConcurrentlyWithIncrement}`,
`PerCPUMemory.ConcurrentAllocFreeAcrossThreadsDoesNotDrift`; the whole binary (18 tests) is run too.

Parquet `ReadManager.cpp` (CSV #2) and `SpillingHashJoin.cpp` (§3.3 list): no gtest exercises
either (the Parquet gtests test footer parsing/prefetcher pieces, single-threaded; ReadManager is
only reached through the Parquet input format). Option (a) is not available; option (c) would be
the `clickhouse` binary itself (`clickhouse local` reading a Parquet file / a spilling join with
`max_threads=2`), which needs the full server build plus `ENABLE_PARQUET` (arrow, thrift); option
(b) would need a harness driving `ReadManager` with a small in-memory Parquet file.

Runs: `scripts/clickhouse/runs.sh TAG EXECS BINARY GTEST_CASE...` (native baseline then c11 per case;
logs `scripts/clickhouse/logs/runs/TAG/`, one-line summary in `summary.txt`).
`run.sh c11 N TIMEOUT BIN ARGS` = `C11TESTER="-v1 -xN"`, `LD_LIBRARY_PATH=lib-next`, 16 GB cap.

## Results (2026-12-09)

`logs/runs/r1000/` (1000 executions each) and `logs/runs/r3000/` (3000 each, see below):

| gtest case | native s/run | c11 s (1000 execs) | ms/exec | result |
|---|---|---|---|---|
| MemoryTrackerParent.ParentAttachedConcurrentlyWithAlloc | 0.030 | 28.5 | 28 | 1000 complete, 0 reports |
| ProfileEvents.ChainAccountsPerThreadUserAndGlobal (reduced) | 0.020 | 36.3 | 36 | 1000 complete, 0 reports |
| ProfileEvents.ChainAccountsWithPerCPUDisabled (reduced) | 0.018 | 31.9 | 32 | 1000 complete, 0 reports |
| ProfileEvents.TraceProfileEventPublishedWhileIncrementing | 0.022 | 30.8 | 31 | 1000 complete, 0 reports |
| ProfileEvents.ParentAttachedConcurrentlyWithIncrement | 0.019 | 28.6 | 29 | 1000 complete; **gtest failure in 485** (F1) |
| PerCPUMemory.ConcurrentAllocFreeAcrossThreadsDoesNotDrift (reduced) | 0.021 | 38.4 | 38 | 989 complete, **11 `[BUG] Abort`** (T2, tool; 50/3000 in r3000) |
| whole binary (18 tests) | 0.032 | 121.6 | 122 | 1000 complete; F1 in 509 |

Second batch, `logs/runs/r3000/` (3000 executions each): ParentAttachedConcurrentlyWithAlloc
73.8 s (25 ms/exec), TraceProfileEventPublishedWhileIncrementing 88.5 s (29 ms), ChainAccountsPerThreadUserAndGlobal
102.2 s (34 ms): all complete, 0 reports; ConcurrentAllocFreeAcrossThreadsDoesNotDrift 108.6 s (36 ms):
2950 complete, 50 `[BUG] Abort`, all T2 ("recursive initialization").

Native: all 18 tests pass (also each case run alone). Native times are whole-process wall times in
the container. No data race was reported in any execution.

Findings, as reported:
* **F1**: `ProfileEvents.ParentAttachedConcurrentlyWithIncrement` fails its assertion
  `gtest_profile_events.cpp:132` `EXPECT_EQ((*parent)[ProfileEvents::Query], 1)` (value 0) in 485 of
  1000 executions (509 of 1000 in the whole-binary run). C11Tester counts these executions as
  bug-free (gtest EXPECT failures do not abort). Never fails natively. Observation, not a
  classification: the test's incrementer thread spins on `attached.load(std::memory_order_relaxed)`
  before calling `counters.increment`, while the main thread does `setParent` (release store of
  `Counters::parent`) and then `attached.store(true, release)`; with the relaxed spin load there is no
  happens-before from `setParent` to the increment, so reading the old `parent == nullptr` is allowed
  by the C11 model. Repro:
  `scripts/clickhouse/runs.sh f1 1000 src/c11_unit_tests_common ProfileEvents.ParentAttachedConcurrentlyWithIncrement`.
  (`MemoryTrackerParent.ParentAttachedConcurrentlyWithAlloc` has the same shape but no assertion.)

## Tool problems

Status at lib-next 21f8ee0/5a65185: T1 **fixed**, T2 **fixed** (repros clean: memcpy_inline 5/5,
guard_tid 200/200). T3 (pipe read) not a problem any more (read/write/pipe are modelled). New: T4
(program-side), T5.

* **T4 (program-side interposition, worked around): program-defined `pthread_mutex_lock`.**
  ClickHouse's thread-wrapper component defines `pthread_mutex_lock`/`unlock`
  in the executable and calls glibc's `__pthread_mutex_lock` (versioned internal symbol), so the
  executable's definition wins over libmodel's and the model never sees any mutex: hangs (new lib)
  or aborts (old lib). Same class as brpc's `NO_PTHREAD_MUTEX_HOOK`. Worked around by building
  with its pthread-wrapping macro set to 0. A minimal program of the same shape
  (`scripts/clickhouse/repro/mutex_interpose.cc`, std::promise/future + the two wrappers) dies
  silently under C11Tester before the banner (status 139, no output), while natively it prints
  `v=7`:
  ```
  cd scripts/clickhouse/repro; B=/home/bdemsky/mc/benchmarks
  $B/bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so c++ -stdlib=libc++ -O1 -g mutex_interpose.cc -o mutex_interpose
  $B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x20" ./mutex_interpose; echo $?   # 139, no output
  ```
  Whether libmodel should detect or tolerate this is for the lead; for the benchmark the override is
  the fix.
* **T5 (new, tool; fixed in libmodel a54f9da, repro prints prctl=mainthr, LargeAllocationTrace 200/200 pass): thread names are not per model thread.** `prctl(PR_SET_NAME)` in one model
  thread changes the name that another model thread reads back with `prctl(PR_GET_NAME)`.
  ClickHouse's `getThreadName()` reads the OS name (prctl) when its thread-local cache is empty;
  after the TraceCollector thread names itself, the main thread reads "TraceCollector", and
  `MemoryTracker::traceLargeAllocation` returns early for the collector's own thread, so only the
  first of 20 large allocations is traced: `MemoryTrackerLargeAllocationTrace.StopsFiringOnceTheBudgetIsSpent`
  fails (`first` = 1, expected 10) in 200/200 executions; natively it passes. Repro
  (`scripts/clickhouse/repro/thread_name.cc`):
  ```
  $B/bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so c++ --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -g thread_name.cc -o thread_name
  $B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x3" ./thread_name   # "main: prctl=worker" (natively prctl=mainthr)
  ```
  (`pthread_setname_np`/`pthread_getname_np` are per thread; only prctl is affected.)

Earlier problems:

* **T1 (new): CDSPass turns `__builtin_memcpy_inline` into a call to `memcpy`.** A program that
  defines its own `memcpy` from `__builtin_memcpy_inline` (ClickHouse's llvm-libc `memcpy`,
  `contrib/libllvmlibc-cmake/string/x86_64_mem_functions.cpp`, compiled `-ffreestanding -fno-builtin`)
  recurses until the stack overflows (`[BUG] Segmentation fault` at a stack-page address in every
  execution, the first thing any ClickHouse test did). Natively the copy stays inline (0 calls in
  `memcpy`). Worked around with `C11TESTER_NATIVE` (above). Repro
  (`scripts/clickhouse/repro/memcpy_inline.cc`):
  ```
  cd scripts/clickhouse/repro; B=/home/bdemsky/mc/benchmarks
  $B/bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so c++ --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/15 -O2 -fno-builtin -g memcpy_inline.cc -o memcpy_inline
  objdump -d memcpy_inline | awk '/<memcpy>:/,/^$/' | grep 'call.*<memcpy>'     # 3 self-calls
  $B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x1" ./memcpy_inline   # stack overflow, status 139
  ```
* **T2 (new): libc++abi static-init guard aborts ("recursive initialization").** Model threads
  share a kernel TID (`gettid()` returns the same value in different model threads), and the
  libc++abi `__cxa_guard_acquire` used by ClickHouse's bundled libc++abi (`InitByteGlobalMutex` with
  `PlatformThreadID`) records the TID of the initializing thread; when a second model thread with
  the same TID reaches a function-local static whose initialization is in progress, libc++abi
  aborts. Seen in `PerCPUMemory.ConcurrentAllocFreeAcrossThreadsDoesNotDrift`: 11/1000 executions
  abort in `std::__thread_local_data()` (libc++ `thread.cpp:107`, called from `std::__thread_proxy`)
  — both test threads start and initialize libc++'s thread-local-data static. Natively never. Repro
  (`scripts/clickhouse/repro/guard_tid.cc`, system libc++/libc++abi of LLVM 21):
  ```
  cd scripts/clickhouse/repro; B=/home/bdemsky/mc/benchmarks
  $B/bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so c++ -stdlib=libc++ -O1 -g guard_tid.cc -o guard_tid
  $B/bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x200" ./guard_tid | grep -E 'recursive|buggy|tid'
  # 176/200 buggy (abort), and "a tid 7" / "b tid 7": both threads report the same TID
  ```
  Natively (`clang++-21 -stdlib=libc++`) 200/200 runs succeed, with distinct TIDs.

## What remains

* Larger sizes / more executions for the dbms suites (200 each so far).
* Parquet ReadManager / SpillingHashJoin: no option (a); (c) needs the full `clickhouse` binary with
  Parquet, (b) a new harness. Not started.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T4 (program-defined `pthread_mutex_lock`): fixed as TI-11 (0e886a1); `repro/mutex_interpose.cc` (libstdc++; libc++ headers are not on the host) 20/20 `v=7` on 6919b54.
