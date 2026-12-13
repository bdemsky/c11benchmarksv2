# L6 ArangoDB (arangodb/arangodb) — bring-up status

* Pinned SHA: `3eea02b3dcdc66615be01899caaf8d9da1a881f5`, shallow, in `src/arangodb`. Submodules
  were fetched at depth 1.
* Top atomic files: `arangod/IResearch/IResearchDataStore.cpp`,
  `arangod/Scheduler/SupervisedScheduler.cpp` and `arangod/Scheduler/WorkStealingThreadPool.cpp`.
  `detail_top_files` also lists `ThreadOwnedList.h` and `ApplicationServer.cpp`.
* Status (2026-12-09 night): **builds native and instrumented** (community edition, Debug,
  maintainer mode, test targets only). The workloads run. Results are below.
* Library: lib-next.
  * Builds used CDSPass 5a65185.
  * Runs b1 used libmodel f318dc2. Runs b2 and the perf runs used daf74de (virtual clock).
  * The c11 binaries were not relinked: libmodel is a shared library.
  * `ldd` of both instrumented binaries resolves `libmodel.so` to `lib-next/libmodel.so`.
* Disk: `build-c11` 6.5 GB, `build-native` 6.0 GB, source with submodules about 3 GB.

## Build (scripts in `scripts/arangodb/`)

* `build.sh c11|native [ninja args]` is run inside `bin/dk`. It is rerunnable: it configures
  once, then runs ninja `-j${JOBS:-6}`.
  * CMake options: `-DCMAKE_BUILD_TYPE=Debug -DUSE_MAINTAINER_MODE=ON -DUSE_GOOGLE_TESTS=ON
    -DUSE_FAIL_ON_WARNINGS=OFF`, with jemalloc and libunwind off and minimal debug info.
  * OpenMP uses libgomp through the cache variables, because the image has no libomp-dev.
  * BLAS/LAPACK come from `blasstub/libblasstub.a`, because the image has no libblas or
    liblapack. These are stubs that abort; only faiss (vector index) references them, and the
    workloads never call it.
  * `-DBUILD_SCHEDULER_PERF_TEST=ON -DMAKE_JOBS=-j4`.
* Image workarounds:
  * `--gcc-install-dir=.../15`, because there is no libstdc++-16-dev.
  * `-fuse-ld=lld`, because ld.bfd rejected the static-library order.
  * `omp.h` comes from libgomp's include directory, via `ompinc/` (flags in c11, `CPATH` in
    native).
* `cc-sel` / `c++-sel` is the c11 compiler. It sends everything to `bin/cc` and `bin/c++`,
  **except the bundled V8 and ICU-legacy external make builds, which are compiled natively**.
  * **NATIVE-like exception:** these builds run their own generated tools (mksnapshot, ICU
    tools) during the build.
  * ICU-legacy `libicuuc64.a` therefore has no `cds_` symbols. This matters for finding F1.
* Commands:
  * `bin/dk scripts/arangodb/build.sh c11 -k 50 arangodbtests arangodb_schedulerperftest`
  * The same command with `native`.
* Patches:
  * `patch_build.sh` plus `patch_build.py`, diff in `patch_build.diff`. These are
    community-edition build fixes. The community edition does not compile at the pin.
  * `reduce_sizes.sh` (diff in `reduce_sizes.diff`) handles the perf test.

`patch_build.py` makes these changes:
1. `Graph/algorithm-aliases.h`: forward-declare `enterprise::SmartGraphProvider` when not
   building Enterprise.
2. `Cluster/ClusterHotBackup.cpp`: include `VocBase/Methods/Version.h`.
3. `Aql/ExecutionEngine.cpp`: guard the two Enterprise includes.
4. `Aql/Optimizer/Rule/HandleViews.cpp`: qualify `aql::Variable` and `aql::functions::` in the
   community stub.
5. `RestServer/ArangodServer.cpp`: provide an empty `EncryptionOptions` when not building
   Enterprise.
6. `tests/Scheduler/CMakeLists.txt`: `arangodb_schedulerperftest` (EXCLUDE_FROM_ALL) also
   links the server libraries that `arangodbtests` links, because its MockServer needs them.

`reduce_sizes.sh` changes `tests/Scheduler/ThreadPoolPerfTest.cpp`:
* Sizes only:
  * `spawn_work`: threads 1,5,11,19 become 1,4, and the 5 s sleep becomes 50 ms.
  * ping-pong: threads {1,5,13,41,67} become {1,4}, balls {1..256} become {1,4}, and the
    2 s sleep becomes 20 ms.
* Two build fixes, because the test does not compile at the pin:
  * add the new `basics::SharedPRNG&` constructor argument of `SupervisedScheduler`, as
    `RebootTrackerTest` does;
  * add a `static_cast` for a narrowing conversion in a braced initializer.

`arangodbtests_activities` (ActivitiesSchedulerTest, EXCLUDE_FROM_ALL) does not link at the
pin. It is missing Scheduler and other symbols, and was dropped.

## Workloads (protocol option (a): the project's tests, sizes reduced only in the perf test)

* `arangodbtests`:
  * `IResearchLinkTest.test_maintenance_{commit,consolidation}` (IResearchDataStore commit and
    consolidation tasks);
  * `RebootTrackerTest.*`, 9 cases (a real `SupervisedScheduler`);
  * `SupervisedSchedulerExecContextTest.*`;
  * `ThreadPoolTest.*`, 5 cases (SimpleThreadPool);
  * `ThreadOwnedListTest.*`, 7 cases.
* `arangodb_schedulerperftest`: `ThreadPoolPerfTest/{0 Lockfree, 1 WorkStealing, 2 Supervised}`
  with `spawn_work`, `ping_pong_{no,deterministic,random}_work`, all reduced.
* WorkStealingThreadPool (top-3) **fails natively** at the pin (finding F2). It is covered only
  through that failure.
* Cost per execution:
  * `arangodbtests` costs about 13 s per execution under C11Tester, whatever the test.
  * In lib-next the model runs from `main`, so every execution repeats `InitGoogleTest`.
    That covers registering about 75,000 tests (parameterized registration), the mock-server
    setup and filtering.
  * Compiling GoogleTest natively did not help (16.5 s → 16.6 s) and was reverted.
  * The natively run test bodies take 0–12 s.
* Run commands:
  * `scripts/arangodb/run.sh c11|native BIN FILTER EXECS TIMEOUT` and `batch.sh`,
    `batch-perf.sh`.
  * Every run uses a 32 GB container memory cap (`dk-mem`). Runs that share a working
    directory need separate `RUNDIR`s (T3).

## Results

Final pass (b2) for `arangodbtests` and the perf runs (`-p`), with libmodel daf74de.
* `arangodbtests` cases ran 10 executions each.
* The wall time is per 10 executions. Divide by 10 for one execution: about 13 s of model-run
  start-up plus the test.
* Native wall time per 10 repetitions (one process, `--gtest_repeat=10`):
  * IResearch maintenance: 117–128 s; the test itself takes about 12 s natively.
  * RebootTracker: about 6 s.
  * ThreadPool: 1.5 s, or 31 s for the two sleeping cases.
  * ThreadOwnedList: about 2 s.
  * SupervisedSchedulerExecContext: 5 s.
* All native runs pass. The perf test natively (10 repetitions of all 4 cases): Lockfree 6 s,
  Supervised 38 s.
* The race-report column counts reports printed in the log.

| Workload | complete/buggy | c11 wall | gtest | race reports | bug reports |
|---|---|---|---|---|---|
| IResearchLinkTest.test_maintenance_consolidation ×10 | 0/10 | 137 s | 0 pass | 0 | 10 × `[BUG] Abort` (F1) |
| IResearchLinkTest.test_maintenance_commit ×10 | 0/10 | 137 s | 0 pass | 0 | 10 × `[BUG] Abort` (F1) |
| RebootTrackerTest.* (9 cases) ×10 | 90/0 | 308–379 s per case | 90 pass | 1–4 per case (R1, R2) | 0 |
| ThreadPoolTest.* (5 cases) ×10 | 50/0 | 174–193 s per case | 50 pass | 0 | 0 |
| SupervisedSchedulerExecContextTest.worker_installs_… ×10 | 10/0 | 173 s | 10 pass | 8 (R1) | 0 |
| ThreadOwnedListTest.* (7 cases) ×10 | 70/0 | 153–192 s per case | 70 pass | 0 | 0 |
| ThreadPoolPerfTest/0 (Lockfree).spawn_work ×200 | 200/0 | 165 s (0.8 s/exec) | 200 pass | 8 (R1) | 0 |
| ThreadPoolPerfTest/0.ping_pong_no_work ×200 | 7 complete, then a run-away execution (T4) | 62 s | 7 pass | 10 | 0 |
| ThreadPoolPerfTest/0.ping_pong_deterministic_work ×200 | 4, then a run-away (T4) | 51 s | 4 pass | 8 | 0 |
| ThreadPoolPerfTest/0.ping_pong_random_work ×200 | 46, then a run-away (T4) | 91 s | 46 pass | 10 | 0 |
| ThreadPoolPerfTest/2 (Supervised).spawn_work ×30 | 30/0 | 124 s | 30 pass | 8 | 0 |
| ThreadPoolPerfTest/2.ping_pong_{no,deterministic,random}_work ×30 each | 90/0 | about 597 s each (20 s/exec) | 90 pass | 10 each | 0 |
| ThreadPoolPerfTest/1 (WorkStealing) | not run under the model: aborts natively (F2) | | | | |

Total for b2 plus perf: 597 complete executions and 20 buggy, plus 3 run-aways.
The earlier b1 pass (libmodel f318dc2, 10 executions per case) gave the same picture.

Findings, recorded exactly as reported (none classified):
* **F1** IResearchLinkTest maintenance tests, 20/20 executions:
  `rbbidata.cpp:144: icu_64_64::RBBIDataWrapper::~RBBIDataWrapper(): Assertion 'fRefCount == 0' failed`.
  * The abort happens in the fixture constructor (single-threaded at that point):
    `MockServer::startFeatures` → `IResearchAnalyzerFeature::prepare` →
    `getStaticAnalyzers` → iresearch `text_token_stream` `parse_vpack_options` →
    `~icu_objects` → `~RuleBasedBreakIterator` → `RBBIDataWrapper::removeReference`.
  * Natively both tests pass, 10/10.
  * ICU-legacy is compiled natively (the cc-sel exception), so the refcount's atomics are
    uninstrumented and the callers are instrumented. A tool artifact is suspected (the known
    instrumented/uninstrumented atomic limitation), but this is not confirmed.
* **F2** `ThreadPoolPerfTest/1.*` (WorkStealingThreadPool) **also aborts natively**, in every
  run, at the 1-thread case. The original sizes also start at 1 thread.
  * Assertion: `stl_vector.h:1263 … vector<unique_ptr<WorkStealingThreadPool::ThreadState>>::operator[]: Assertion '__n < this->size()' failed`.
  * Location: `WorkStealingThreadPool.cpp:250`, `pool._threadStates[h]` with `h = hint->load()`.
    `hint` is initialised to `NoHint`.
  * Under the model it fails the same way, in execution 1.
* **R1** boost::lockfree::queue inside SupervisedScheduler and LockfreeThreadPool. These are
  races between an atomic `tagged_ptr` load or payload copy in `queue::pop`
  (`queue.hpp:483/503`, from `SupervisedScheduler::getWork` `SupervisedScheduler.cpp:743`, and
  `LockfreeThreadPool::pop` `LockfreeThreadPool.cpp:118`) and the plain node writes in
  `queue::push` / freelist `node` construction (`queue.hpp:357/378`). This is the queue's
  freelist node-reuse pattern.
* **R2** RebootTrackerTest: the destructor of `(anonymous)::RetryThread`
  (`arangod/Network/NetworkFeature.cpp:76`), run from `unique_ptr<Thread>::reset`, races with
  another thread (10 reports).


## Tool problems

**T3: concurrent runs in one working directory share the program-output file.**

* The model writes program output to `./C11FuzzerTmp<pid>` (`common.cc` `redirect_output`).
  PIDs inside separate containers repeat.
* Two `arangodbtests` runs started together in `build-c11` showed each other's
  "Program output from execution 1". The logs are kept in `logs/runs/void/`.
* The reproducer `repro/outclash.sh` (two `outclash` runs in one directory) did **not**
  reproduce the clash.
* Workaround: give each run its own directory (`RUNDIR` in `run.sh`). The b1 runs were
  repeated serially.

**T4: run-away executions use up the host's memory.**

* `ThreadPoolPerfTest/0.ping_pong_*` (LockfreeThreadPool) had an execution that never ended.
  It reached about 200 GB RSS and the **host** OOM killer killed it, twice (20:58 and 21:05;
  `journalctl -k`).
* A `d1.exe` process belonging to another job was OOM-killed at 20:52, while my first
  ping-pong run was growing.
* Since then every ArangoDB run uses `dk-mem` (a 32 GB cap). The capped reruns end
  `rc=137` after 4–7 complete executions.
* Not triaged further. gdb with `follow-fork-mode child` follows only execution 1.

## What remains

* `arangodbtests` per-execution cost (about 13 s of model-run startup) limits executions.
  Each case ran 10 executions.
* WorkStealingThreadPool: F2 must be resolved upstream, or the 1-thread case removed (a test
  change), before it can be explored.
* F1 (ICU refcount assertion): needs triage. It is likely the instrumented/uninstrumented
  atomic boundary: ICU-legacy is native, and IResearch reaches it from instrumented code.
* T4 ping-pong run-aways: triage.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T3 (`C11FuzzerTmp<pid>` output clash): **FIXED (6919b54)**: two concurrent `outclash` runs (`-x10`) in one directory: no cross-lines, no capture file left (O_TMPFILE). T4 was fixed as TI-3 (77abe03); F1 as TI-4.
