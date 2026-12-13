# L2 YugabyteDB (yugabyte/yugabyte-db) — bring-up status

* Pinned SHA: `8dc0c4b10a6cdcdabcad9404008df502f7317b78` (shallow fetch) in `src/yugabyte`.
* Top atomic files (§3.3): `src/yb/client/transaction.cc`, `src/yb/consensus/log.cc`,
  `src/yb/tablet/tablet_peer.cc`.
* Status (2026-12-09 night): **builds native + instrumented (release); workload runs, but most
  log-test cases never finish an execution under C11Tester (tool problem T2, unresolved).**
  Results are at the end of this file.
* Lib: lib-next. Builds: CDSPass 5a65185. Runs: libmodel c11tester daf74de, which has the
  virtual clock. `ldd` of the instrumented test binaries resolves `libmodel.so` to
  `/home/bdemsky/mc/benchmarks/lib-next/libmodel.so`.
* Disk: about 17 GB in total. That is the source plus postgres build (5 GB), the instrumented
  build root `src/yugabyte__build` (7 GB, including an older debug tree), the native tree inside
  `src/yugabyte/build`, and the prebuilt third-party archive (`deps/yb-opt`, 4 GB; tarballs in
  `deps/yb-thirdparty`, 1.5 GB).

## Build (scripts in `scripts/yugabyte/`)

The build uses `yb_build.sh` with YugabyteDB's prebuilt third-party archive for
Ubuntu 24.04 / clang 21. That archive includes its own uninstrumented libc++, and it embeds
`/opt/yb-build/...` paths.

* `dk-yb` is `bin/dk` plus three things:
  * a bind mount of `deps/yb-opt` at `/opt/yb-build`;
  * an empty, read-only directory at clang-21's compiler-rt path, because YB's CMake requires
    that directory to exist;
  * an optional memory cap `DK_MEM`.
* `env.sh` sets `YB_THIRDPARTY_DIR`, `YB_LLVM_TOOLCHAIN_DIR=/usr/lib/llvm-21`,
  `YB_PYTHON_VERSION=3.14`, `CMAKE_POLICY_VERSION_MINIMUM=3.5` (for kiwi), and the lib-next
  `C11TESTER_DIR` and `CDSPASS_PLUGIN`.
* `mkvenv.sh`: the image has no `python3-venv`/`ensurepip`. It builds the venv with
  `--without-pip`, then bootstraps pip and installs `requirements_frozen.txt`. This is a network
  fetch of dependencies only.
* `build.sh native|c11 TARGETS` runs
  `./yb_build.sh release --clang21 --with-tests --no-java --no-tcmalloc -jN --target ...`.
  * For `c11` it adds `YB_RESOLVED_C_COMPILER=bin/cc`, `YB_RESOLVED_CXX_COMPILER=bin/c++` and
    `YB_USE_EXTERNAL_BUILD_ROOT=1`, so the instrumented tree is
    `src/yugabyte__build/release-clang21-dynamic-ninja`.
  * The native tree is `src/yugabyte/build/release-clang21-dynamic-ninja`.
  * tcmalloc is off; C11Tester needs the libc malloc.
* `build-c11.sh TARGETS` handles the build-time generators (`protoc-gen-insertions`,
  `protoc-gen-yrpc`, `bfql_codegen`, `bfpg_codegen`).
  * When these are instrumented, they print the C11Tester banner on stdout, which breaks the
    protoc plugin protocol.
  * So they are built natively, and the native binaries are copied over the instrumented ones.
  * Ninja may relink the instrumented tools when a library changes, so the script copies and
    retries up to four times.
  * **NATIVE-like exception:** build tools only; they are not part of any workload.
* Commands:
  * instrumented: `JOBS=6 scripts/yugabyte/build-c11.sh log-test mt-log-test tablet_peer-test`
  * native: `JOBS=4 scripts/yugabyte/build.sh native log-test mt-log-test tablet_peer-test`
* Release, not debug. In the debug build every test aborted in its fixture, in a DCHECK in
  `rw_semaphore.h:88` (`unlock_shared()` with no shared locks held). That failure is tool
  problem T1, described below.

### `patch_build.sh` (diff in `patch_build.diff`; idempotent)

The first four changes are build-system only:
1. `python/yugabyte/build_postgres.py`: NLS is off, because there is no `msgfmt`/gettext in
   the image.
2. `python/yugabyte/build_postgres.py`: postgres is built with `-Wno-error` instead of
   `-Werror`. glibc 2.43's C23 `strchr` makes `guc.c` warn.
3. `src/postgres/src/interfaces/libpq/libpq_check.pl`: ignore `cds_func_exit`, which CDSPass
   adds to libpq.
4. `CMakeLists.txt`: when tcmalloc is off, shared libraries are linked with
   `--allow-shlib-undefined` (the same policy as the default tcmalloc build). Executables are
   still checked. Without this, `libyb_pggate_util.so` fails to link: it does not list `yb_ash`
   or `yb_dockv`.

The fifth change is a **workaround for tool problem T1**:

5. `src/yb/gutil/atomicops-internals-x86.h`: the inline-asm `lock cmpxchg`, `xchg`,
   `lock xadd` and `mfence` are replaced by the equivalent seq_cst `__atomic` builtins. These
   compile to the same instructions natively, and C11Tester models them. The native tree was
   rebuilt from the same source.

No other source is changed; there are no test or size changes.

## Workload (protocol option (a))

* `tests-consensus/log-test` covers `log.cc` (top-2). All 60 enabled cases were run. Each
  test appends through the log's appender `TaskStream` on the `log` thread pool, plus segment
  allocation tasks. Some cases are explicitly concurrent (`ConcurrentAllocateSegmentAndRollOver`,
  `CopyToWithConcurrentGc`, `ReadReplicatesInRangeDuringConcurrentLogClose`).
* `tests-consensus/mt-log-test MultiThreadedLogTest.TestAppends` is reduced with flags only:
  `--num_writer_threads=2 --num_batches_per_thread=5`. The defaults are 1 and 2000.
* `tests-tablet/tablet_peer-test` covers `tablet_peer.cc` (top-3). Three cases were run:
  `TestLogAnchorsAndGC`, `TestActiveOperationPreventsLogGC` and
  `TestRollLogAfterTabletPeerShutdown`.
* `transaction.cc` (top-1) is **not covered**. Its tests (`client-test`, the transaction tests)
  need a MiniCluster, which runs master, tserver, RPC and postgres processes. They were not
  attempted.
* Runs:
  * c11: `scripts/yugabyte/run.sh c11 BIN FILTER EXECS TIMEOUT`, or the batch scripts
    `batch2.sh`, `batch3.sh` and `batch4.sh`.
  * native: `scripts/yugabyte/native-all.sh` (`--gtest_repeat`).
  * Each run gets its own `TEST_TMPDIR` and a 24 GB container memory cap.
  * The logs are in `logs/runs/`, and `summarize.sh` produces summaries.

## Tool problems

**T1: inline-asm atomics are not modelled.** Reproducer: `scripts/yugabyte/repro/asmcas.c`,
with output in `out-asmcas.txt`.

* gutil's x86 atomics do the CAS in `asm("lock; cmpxchgl")`, which CDSPass cannot see.
  The later volatile load is modelled, and it reads the model's last store: the plain
  constructor store of 0. The real value is 1.
* Build: `bin/dk env C11TESTER_DIR=$B/lib-next CDSPASS_PLUGIN=$B/lib-next/libCDSPass.so cc -g -O0 asmcas.c -o asmcas`
* Run: `bin/dk env LD_LIBRARY_PATH=$B/lib-next C11TESTER="-v1 -x3" ./asmcas`
* Result: "load after asm CAS saw 0, expected 1" and `[BUG] Abort` in 3/3 executions, with
  libmodel daf74de. The native build exits 0.
* Control `builtincas.c` (the same code with `__atomic_compare_exchange_n`): 3/3 clean.
* In YB this aborts every debug test in `rw_semaphore.h:88`. In release it silently gives
  wrong values.
* Worked around by patch 5.

**T2: never-ending executions in most log-test cases.**

* Symptom: an execution never ends, and memory grows by about 0.4 GB/s. With `-m 100000 -r`
  it grows more slowly but still does not end (600 s).
* Native: every case passes in under 1 s.
* This happens with and without the T1 workaround, and with libmodel f318dc2 and daf74de.
* Reproducer (the full test; the reductions below do not reproduce it):
  `DK_MEM=24g scripts/yugabyte/run.sh c11 tests-consensus/log-test LogTest.TestMultipleEntriesInABatch 3 300`
  ends with `execution process 8 killed by signal 9` (cgroup OOM).
* gdb sampling of the instrumented test with the T1 workaround (`logs`/`tmp/gdb3`, `tmp/gdb4`):
  * The test thread is in `Log::Close` → `Log::Appender::Shutdown` → `~TaskStream` →
    `~ThreadPoolTokenImpl` → `ThreadSubPoolBase::Shutdown` (`thread_pool.cc:864`).
  * It busy-waits (`sleep_for(1ms)`, the virtual clock) until
    `std::weak_ptr<void> run_token.expired()` is true. It never becomes true.
  * Workers take that run token with `weak_ptr::lock()`, which is
    `std::__1::__shared_weak_count::lock()`, out of line in YB's prebuilt **uninstrumented**
    libc++.so. The matching release and `use_count()` are inline and instrumented.
  * Suspected cause: the known limitation that an atomic shared between instrumented and
    uninstrumented code reads only the model's history.
  * Before the T1 workaround, the samples showed idle `log` pool workers and the
    `LongOperationTracker` thread spinning in timed condvar waits. The test thread was not
    visible.
* Reductions that do **not** reproduce it, each 3–20 executions clean:
  * `repro/waitfor.cc` and `repro/waitfor2.cc` (timed condvar loops), with libstdc++ and with
    YB's libc++ (`build-waitfor-libcxx.sh`);
  * `repro/weakexp.cc` (the weak_ptr run-token pattern built against YB's libc++,
    `build-weakexp.sh`). Under the model `use_count()` there shows the real value after the
    out-of-line `lock()`.
* Not resolved.
* Workaround idea, not done: build YB's third-party libc++ instrumented. That means rebuilding
  YB thirdparty.

## Results

Final pass, b4: the release build with the T1 workaround and libmodel daf74de.
* Each case ran with `-x3` and a 90 s timeout.
* The container has a 24 GB memory cap, so "killed by signal 9" means that cap was reached.
* The native column is the wall time for 3 repetitions (`--gtest_repeat=3`), including about
  0.4 s of container start-up. All 64 native runs pass.
* The c11 wall time includes the same start-up.

| Test | c11 execs (complete/buggy) | c11 wall | outcome | native (3 reps) |
|---|---|---|---|---|
| log-test-LogTest.TestReuseLastSegment | -/- | 44.3 s | killed by signal 9 (rc 137) | 0.8 s |
| log-test-LogTest.TestReuseLastSegmentWithDirectIO | -/- | 45.2 s | killed by signal 9 (rc 137) | 1.3 s |
| log-test-LogTest.TestMultipleEntriesInABatch | -/- | 45.5 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.TestFsync | 3/0 | 2.3 s | gtest pass 3, fail 0 | 0.6 s |
| log-test-LogTest.TestFsyncInterval | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.TestFsyncIntervalPhysical | -/- | 45.7 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.TestFsyncDataSize | -/- | 90.9 s | timeout, no execution finished | 4.8 s |
| log-test-LogTest.TestOverdueEntrySyncsWithoutFurtherAppends | 3/0 | 2.0 s | gtest pass 3, fail 0 | 1.0 s |
| log-test-LogTest.TestBackgroundSyncIsNoOpUnderDurableWalWrite | 3/0 | 2.1 s | gtest pass 3, fail 0 | 0.6 s |
| log-test-LogTest.TestNoBackgroundSyncWhenIntervalDisabled | 3/0 | 2.1 s | gtest pass 3, fail 0 | 1.2 s |
| log-test-LogTest.WalStateAfterTailReplacedByEarlierTerm | -/- | 50.1 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.WalStateOfReplayedEntriesWithoutActiveSegment | -/- | 47.4 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.WalStateOfReplayedEntriesAfterCloseWithoutActiveSegment | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestSizeIsMaintained | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestLogNotTrimmed | 3/0 | 2.3 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestBlankLogFile | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestTruncateLogInEntry | -/- | 46.8 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestTruncateLogInHeader | -/- | 44.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestCorruptLogInEntry | -/- | 46.0 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestCorruptLogInHeader | -/- | 45.9 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestLogMetrics | -/- | 91.1 s | timeout, no execution finished | 1.8 s |
| log-test-LogTest.TestLogMetricsWithSegmentReuse | -/- | 90.9 s | timeout, no execution finished | 0.9 s |
| log-test-LogTest.TestWalSyncOverdueMetric | -/- | 44.9 s | killed by signal 9 (rc 137) | 4.8 s |
| log-test-LogTest.TestWalSyncOverdueMetricUnderDurableWalWrite | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.6 s |
| log-test-LogTest.TestWalSyncOverdueMetricWhenIntervalDisabled | 3/0 | 2.6 s | gtest pass 3, fail 0 | 1.2 s |
| log-test-LogTest.TestSegmentRollover | -/- | 90.9 s | timeout, no execution finished | 1.7 s |
| log-test-LogTest.TestWriteAndReadToAndFromInProgressSegment | -/- | 47.0 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestGCWithLogRunning | -/- | 46.4 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.ReadReplicatesInRangeDuringConcurrentLogClose | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestGCOfIndexChunks | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestRetentionDiagnostics | -/- | 46.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestWaitUntilAllFlushed | -/- | 1.3 s | killed by signal 11 (rc 139); 1 race reports | 0.5 s |
| log-test-LogTest.TestLogReopenAndGC | -/- | 47.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestWriteManyBatches | -/- | 48.3 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestLogReader | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestLogReaderReturnsLatestSegmentIfIndexEmpty | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestOpIdUtils | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.TestReadLogWithReplacedReplicates | -/- | 46.1 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestReadReplicatesHighIndex | -/- | 44.7 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestReadReplicatesWithInsufficientMemory | -/- | 41.6 s | killed by signal 9 (rc 137) | 0.9 s |
| log-test-LogTest.TestReadReplicatesWithOnlyPartialMemory | -/- | 76.8 s | killed by signal 9 (rc 137) | 0.9 s |
| log-test-LogTest.TestReadReplicatesInRangeWithZeroMaxBytes | -/- | 45.0 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.AllocateSegmentAndRollOver | -/- | 42.4 s | killed by signal 9 (rc 137); 1 race reports | 0.5 s |
| log-test-LogTest.ConcurrentAllocateSegmentAndRollOver | -/- | 41.6 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.CopyTo | -/- | 42.3 s | killed by signal 9 (rc 137) | 0.6 s |
| log-test-LogTest.CopyToWithConcurrentGc | -/- | 55.9 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.CopyUpTo | -/- | 46.9 s | killed by signal 9 (rc 137) | 0.9 s |
| log-test-LogTest.CopyUpToPastOverwrittenEntryWithSameIndex | -/- | 47.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.CopyUpToLastEntryOfSegmentSkipsRead | -/- | 46.4 s | killed by signal 9 (rc 137) | 0.4 s |
| log-test-LogTest.CopyToFromInitializedStateReusingLastSegment | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.CopyToFromInitializedStateRebuildingLastSegment | -/- | 47.8 s | killed by signal 9 (rc 137) | 0.4 s |
| log-test-LogTest.CopyToFromInitializedStateFooterlessSingleSegment | -/- | 49.1 s | killed by signal 9 (rc 137) | 0.7 s |
| log-test-LogTest.TestLogIndex | -/- | 46.5 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.AsyncRolloverMarker | -/- | 49.3 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.TestSegmentAllocationFailureAndRecovery | -/- | 45.6 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.LazySegmentAllocation | 3/0 | 2.2 s | gtest pass 3, fail 0 | 0.5 s |
| log-test-LogTest.QuiescentMarker | -/- | 1.1 s | killed by signal 11 (rc 139) | 0.5 s |
| log-test-LogTest.QuiescentMarkerLeftoverSegments | -/- | 47.8 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.CloseActiveSegmentDropsAllocatedSegment | -/- | 47.2 s | killed by signal 9 (rc 137) | 0.5 s |
| log-test-LogTest.QuiescentMarkerResetsSegmentSize | -/- | 48.4 s | killed by signal 9 (rc 137) | 0.7 s |
| mt-log-test-MultiThreadedLogTest.TestAppends | 3/0 | 2.4 s | gtest pass 3, fail 0; 2 race reports | 0.5 s |
| tablet_peer-test-TabletPeerTest.TestLogAnchorsAndGC | -/- | 38.7 s | killed by signal 9 (rc 137) | 0.5 s |
| tablet_peer-test-TabletPeerTest.TestActiveOperationPreventsLogGC | -/- | 39.1 s | killed by signal 9 (rc 137) | 0.5 s |
| tablet_peer-test-TabletPeerTest.TestRollLogAfterTabletPeerShutdown | -/- | 38.9 s | killed by signal 9 (rc 137) | 0.4 s |

Summary:
* **13 of 64** workloads finish all their executions: 39 complete executions, 0 buggy. Those
  are 12 log-test cases plus `mt-log-test` (2 writers × 5 batches).
* An instrumented execution of a short case takes about 0.6 s; the same case natively takes
  0.1–0.2 s.
* **49** run away with T2 (cgroup OOM at 24 GB) or time out with no execution finished.
* **2** crash in execution 1.

Earlier passes:
* b2: no T1 workaround, libmodel f318dc2, run before the virtual clock.
* b3: partial, libmodel daf74de.
* In b2 these cases also completed: `TestOverdueEntrySyncsWithoutFurtherAppends` failed
  `log-test.cc:521` in 3/3 executions, and `TestWalSyncOverdueMetric` failed `log-test.cc:885`
  (`overdue_ms > 0`) in 3/3. Both waited on real time. Both failures are gone with the virtual
  clock: the first passes 3/3 in b4, the second now runs away (T2).
* b2 also had crashes, as reported:
  * `TestFsyncDataSize`: SIGSEGV calling a null function in `Log::Appender::GroupWork`.
  * `TestLogMetrics`: `free(): chunks in smallbin corrupted` in `~LogEntryBatch`.
  * `TestWriteAndReadToAndFromInProgressSegment` and `TestRetentionDiagnostics`: SIGSEGV in
    `~FunctorThreadPoolTask`.
  * All were without the T1 workaround. In b4 these cases run away instead.

Findings, recorded exactly as reported (none classified):
* **R1** `mt-log-test` `MultiThreadedLogTest.TestAppends`: 2 race reports, write/write in
  `yb::log::Log::AsyncAppend` (called from `Log::TEST_ReserveAndAppend`) between the two
  writer threads. All 3 executions completed and passed.
* **R2** `LogTest.AllocateSegmentAndRollOver`: 1 write/write race report before the run-away.
  It was not symbolized.
* **C1** `LogTest.TestWaitUntilAllFlushed`: a write/write race (threads 1 and 3), then SIGSEGV
  at address 0 in `LongOperationTrackerHelper::Execute()`, in execution 1.
* **C2** `LogTest.QuiescentMarker`: SIGSEGV at address 4 in the thread-pool
  `Worker::Execute()`, in execution 1.
* Logs: `scripts/yugabyte/logs/runs/c11-*-b4.txt`.


## What remains

* T2 blocks most log-test cases. It needs a tool-side look, or an instrumented libc++ in YB's
  third-party build.
* `transaction.cc` (top-1): only reachable through MiniCluster tests. Not attempted.
* The debug build exists (`src/yugabyte__build/debug-clang21-dynamic-ninja`, without the T1
  workaround). It is not used.

## Finding (2026-12-12, TI re-check with next a35c72e): PreparerImpl lost wakeup (C11-allowed, x86-forbidden)
In `TabletPeerTest.TestLogAnchorsAndGC` and `TestActiveOperationPreventsLogGC`, main can wait forever in `CountDownLatch::Wait`:
- In `PreparerImpl::Submit`, the failed CAS on `running_` (preparer.cc:213) reads the thread's own stale `true`.
- Meanwhile the worker's `running_.exchange(false)` (:246) is followed by `active_tasks_.load` (:248), which reads 0, so the worker exits.

This is store buffering through acq_rel RMWs. x86 forbids it, because locked instructions are full fences; making the operations seq_cst fixes it. It is like V8 F2. Evidence: session runs in logs/ti-recheck/ybgdb/.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T1 (inline-asm atomics): **FIXED (6919b54)**: `repro/asmcas.c` `-x3` 3/3 clean (TI-1). Patch 5 (asm → `__atomic`) is likely no longer needed (not rebuilt).
* T2: fixed (TI-2, a35c72e). C1/C2 (TI-6): **not rechecked** (needs the YB log-test run).
