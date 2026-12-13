# L5 RocksDB (facebook/rocksdb) — bring-up status

* Pinned SHA: `cf7886309a1790105c742c903f0cef3732e884bd` (shallow fetch) in `src/rocksdb`.
* Top atomic files (CSV `top_atomic_files`): `memtable/write_buffer_manager.cc`, `db/write_batch.cc`,
  `db/db_impl/db_impl_compaction_flush.cc` (then `monitoring/thread_status_updater.cc`,
  `db_stress_tool/db_stress_shared_state.h`, `db/write_thread.cc`). §3.3 (`detail_top_files`) lists
  `write_buffer_manager.cc`, `db_impl_compaction_flush.cc`, `utilities/transactions/write_prepared_txn_db.cc`.
* Tool: lib-next (libmodel c11tester 0617f6d, CDSPass c11tester-llvm 2887a9e), via
  `C11TESTER_DIR=CDSPASS_PLUGIN=…/lib-next`; runs use `LD_LIBRARY_PATH=…/lib-next` and every run log
  starts with the `ldd` line showing `lib-next/libmodel.so`.
* Status: **builds (native + instrumented) and runs**. Workload = protocol option (a), the project's own
  gtest cases for the owning components, sizes reduced. No crash/hang of the model; four new tool
  problems (T1–T4 below, with reproducers) cause all of the crashes and most of the race reports and
  test failures seen.

## Build (scripts in `scripts/rocksdb/`)

```
bin/dk scripts/rocksdb/reduce_sizes.sh        # size reductions, idempotent; diff in reduce_sizes.diff
bin/dk scripts/rocksdb/build.sh native write_buffer_manager_test db_flush_test inlineskiplist_test db_write_buffer_manager_test db_write_test
bin/dk scripts/rocksdb/build.sh c11    write_buffer_manager_test db_flush_test inlineskiplist_test db_write_buffer_manager_test db_write_test
```
`build.sh` = CMake/Ninja, `-DCMAKE_BUILD_TYPE=Debug -DWITH_TESTS=ON -DWITH_GFLAGS=OFF -DWITH_LIBURING=OFF
-DWITH_JEMALLOC=OFF`, all compression off, tools/benchmarks off, `-DROCKSDB_BUILD_SHARED=OFF
-DFAIL_ON_WARNINGS=OFF -DPORTABLE=1`; `JOBS` (default 6); c11 mode uses `bin/cc`/`bin/c++` with the
lib-next runtime/plugin (env overridable). Rerunnable (configures once, then incremental), so a new
lib-next only needs `ninja -C src/rocksdb/build-c11 -t clean` + the c11 line. Only the static
`librocksdb` + `testutillib` + the five test binaries are built (~400 ninja steps).
* No plugin problems; the whole library is instrumented. No `C11TESTER_PLAIN_SKIP`/`C11TESTER_NATIVE`.
* No container workarounds needed (the earlier gcc-16 `-lstdc++` problem is gone in the image).
* Disk: 3.2 GB.

## Workload (protocol option (a))

Components owning the top-file atomics and the tests used (all unmodified except counts):

| Component (file) | Test binary / cases | Reduction (`reduce_sizes.diff`) |
|---|---|---|
| WriteBufferManager, FlushInitiatorRegistry sorter + flush-handoff workers (`write_buffer_manager.cc`) | `write_buffer_manager_test`, all 42 cases | `DeregistrationReclaimsRegistryState` 1000 rounds → 4; `LargeFlushInitiatorRegistry` 10000 DBs → 8 |
| WBM in a DB, flush scheduling/stalls (`write_buffer_manager.cc`, `db_impl_compaction_flush.cc`) | `db_write_buffer_manager_test`, all 57 cases | none |
| Background flush (`db_impl_compaction_flush.cc`) | `db_flush_test`: FlushInLowPriThreadPool, ManualFlushWithMinWriteBufferNumberToMerge, CFDropRaceWithWaitForFlushMemTables, FireOnFlushCompletedAfterCommittedResult, ListenerWaitWaitsForOnFlushCompleted (the multi-threaded ones) | none |
| WriteBatch insert / WriteThread group commit (`write_batch.cc`, `write_thread.cc`) | `db_write_test`: PipelinedWriteRace, WriteStallRemoveNoSlowdownWrite, WriteThreadHangOnWriteStall, WriteThreadWaitNanosCounter, IOErrorOnWALWritePropagateToWriteThreadFollower, LockWALConcurrentRecursive, ConcurrentlyDisabledWAL (×3 params each) | ConcurrentlyDisabledWAL 10 threads × 10 → 2 × 2; IOErrorOnWAL… 5 threads → 2 |
| InlineSkipList (§3.3 "isolable") | `inlineskiplist_test` ConcurrentRead1, ConcurrentInsert1–3, ConcurrentInsertWithHint2 | 1000 rounds × 1000 keys → 2 × 8 |

Not covered: `write_prepared_txn_db.cc` (transactions tests not built), `db_stress`.
Dropped: `DBFlushTest.StatisticsGarbageBasic` (single writer, 2000 puts; >9 min per execution).

Run: `scripts/rocksdb/run.sh c11|native BINARY 'Suite.Case' EXECS TIMEOUT` (memory-capped container,
fresh `TEST_TMPDIR`, `-v1`, preloads `munmap_shim.so` (T2); `GETTID_SHIM=1` also preloads
`gettid_shim.so` (T3)); `scripts/rocksdb/run_cases.sh BINARY EXECS TIMEOUT LOGDIR CASE...` runs a list
and writes `LOGDIR/summary.txt`; `bin/dk scripts/rocksdb/classify.sh src/rocksdb/build-c11 LOG...`
groups race reports by symbolized site. Case lists: `wbm_cases.txt`, `dbwbm_cases.txt`,
`flush_cases.txt`, `dbwrite_cases.txt`. Logs: `scripts/rocksdb/logs/*/`.

## Results

Time per execution: instrumented = run wall time / executions (`-x N` in one process); native = one
process running the same single gtest case. Totals: **23,180 executions** in 132 case runs, no model
crash, no hang, no `[BUG]` execution (after the T2 shim); `summarize.py` over the `summary.txt` files.

| Campaign (logs) | Cases | Execs | Instr. s/exec | Native s/run | Test failures | Race reports |
|---|---|---|---|---|---|---|
| WBM unit, `write_buffer_manager_test` (`logs/wbm500`) | 42 | 21,000 (500 each) | 0.068 | 0.026 | 2 cases, 492/500 + 497/500 (F3, T4) | 9 cases, all T1 |
| WBM in DB, `db_write_buffer_manager_test` (`logs/dbwbm20`) | 57 | 1,140 (20 each) | 1.9 | 0.12 | 16 cases, ~178 execs (F3) | 15 cases: R1, R2 |
| Flush, `db_flush_test` (`logs/flush20`) | 5 | 100 (20 each) | 1.0 | 0.35 | 0 | 2 cases: R1 |
| Write path, `db_write_test` (`logs/dbwrite20`, LockWAL rerun `logs/dbwrite20-gettid`) | 19 | 380 + 60 | 3.2 (ConcurrentlyDisabledWAL 16 s, rest ~1 s) | 0.26 | WriteThreadWaitNanosCounter/0,/1 8/20 (F3); LockWALConcurrentRecursive 60/60 without the gettid shim (T3), 0/60 with it | 3 cases (with shim): T1 |
| InlineSkipList (`logs/skiplist100`) | 5 | 500 (100 each) | 0.084 | 0.024 | 0 | 0 |

Native: every selected case passes (the DB WBM cases that fail under the model also pass 180/180 in a
30× `--gtest_repeat` native run).

## Findings (as reported; classification is a reading of the source)

* **R1 vptr store at destructor entry vs. virtual call from a flush thread** (db_impl_compaction_flush.cc
  call path; 16 reports in 1240 DB-level executions). Sites: `DBImpl::FindObsoleteFiles`
  db_impl_files.cc:239 and `PurgeObsoleteFiles` db_impl_files.cc:687 (both the virtual call
  `OwnTablesAndLogs()`, from `BackgroundCallFlush` :5169/:5184) and `DBImpl::~DBImpl` db_impl.cc:1467.
  Disassembly: the first instruction of `~DBImpl` is the instrumented vptr store (`cds_store64` on
  `this`), the flush thread does `cds_load64` of `*this` for the virtual call. So the destructor has
  started while a background flush still runs (the destructor waits for `bg_flush_scheduled_` only later,
  in `CloseHelper`). The stored value equals the old one (dynamic type is `DBImpl`), so this is the
  benign "same-value vptr update" that TSan deliberately suppresses; formally the BG thread uses the
  object after its destructor began. Classification: benign/intended (C++-formal race), not verified
  further. Repro: `scripts/rocksdb/run.sh c11 db_flush_test DBFlushTest.ListenerWaitWaitsForOnFlushCompleted 20 1800`.
* **R2 snapshot list** (unclassified; 12 reports): read of `oldest->number_` in
  `ShardedSnapshotList::OldestOr` (snapshot_impl.h:291, under `LockAll()`) from
  `InstallSuperVersionAndScheduleWork` (db_impl_compaction_flush.cc:6473, a top-3 file) and
  `LoadSnapshots` (db_impl.h:1254). The write side is not in the report (C11Tester prints only the
  second access); not resolved. Repro:
  `scripts/rocksdb/run.sh c11 db_write_buffer_manager_test 'DBWriteBufferManagerTest.FlushLargestAcrossDBsSkipsStalledDB' 20 1800`.
* **F3 test-assertion failures caused by timed waits that expire too early (T4)**, all pass natively:
  * `BackgroundFlushCycleTest.FailedCandidateCycleBacksOff` 492/500 and `ReranksAfterProgress` 497/500:
    `EXPECT_GE(elapsed_ms, 10)` for the WBM back-off/re-rank delay (`cv.TimedWait(now + interval)`), the
    model returns the timeout after 0–3 ms (repro `timedwait3.cc`).
  * `db_write_buffer_manager_test`: `ASSERT_FALSE(cv.TimedWait(now + 30 s))` fails
    (FlushLargestAcrossDBsDetectsNoOpAfterSelection 8/20 at :2158, BypassesBusyLowPool 9/40 at :2340,
    SelfFlushesBeforeStall 2/20 "writer never came back" at :1784) after about 1 s of wall time; the
    stall-count assertions (SharedWriteBufferAcrossCFs2, SharedWriteBufferLimitAcrossDB/1, MixedSlowDown*,
    `wait_count_db`/`num_dbs + 1` mismatches, 10 cases) are consistent with
    `WBMStallInterface::BlockFor`'s timed wait expiring early and re-blocking (not proven);
    SkipsWriteStoppedDB 11/40 (`prop == "1"` at :1601) unclassified.
  * `DBWriteTest.WriteThreadWaitNanosCounter/0,/1` 8/40: `write_thread_wait_nanos > 2 ms` (sleep-based
    timing check; time does not pass under the model).
* All WBM-unit race reports (9 cases, 6 sites, ~6 reports per case) are T1: `SystemClock::Default()`
  (env_posix.cc:514) called from the sorter `FlushInitiatorRegistry::Run` (write_buffer_manager.cc:597)
  and the handoff worker (:468). The `db_write_test` races are T1 too (`GetBasicHelper()` static helper,
  advanced_cache.h:191 via `LRUCacheShard::CreateHandle`).
* No WBM, WriteThread, WriteBatch, flush or InlineSkipList finding otherwise.

## Tool problems (reproducers in `scripts/rocksdb/repro/`)

Build/run any reproducer: `bin/dk scripts/rocksdb/repro/build_run.sh X.cc 100` (uses lib-next), or
the commands given.

* **T1 function-local static initialization not modelled** (`static_local.cc`): two threads call a
  function whose local `static std::shared_ptr<Obj>` is initialized on first use; C11Tester reports
  data races on the static and on the object (100 executions → 2 race sites), because the
  `__cxa_guard_acquire/release` synchronization inside libstdc++ is invisible to the model (same class as
  the old pthread_once problem). False positives in RocksDB: every `SystemClock::Default()` /
  `Env::Default()` caller (WBM sorter and handoff workers) and the cache-item helpers
  (`GetBasicHelper()` in `cache/typed_cache.h`).
* **T2 munmap does not forget model state** (`mmap_reuse.cc`): after an atomic store to an anonymous
  mapping, `munmap` + `mmap` (same address) and a relaxed load returns the old value 12345 instead of 0,
  although the real memory is 0 (3/3 executions abort; native prints 0). In RocksDB this made
  `AutoHyperClockCache` (mmap'ed table) read stale slot metadata and call a garbage deleter:
  `[BUG] Segmentation fault` in `ClockHandleBasicData::FreeData` (clock_cache.cc:365) during
  `DB::Open` → `VerifyRocksDBOptionsFromFile`, 5/6 single-execution processes of
  `DBFlushTest.CFDropRaceWithWaitForFlushMemTables` (log `logs/db1/cfdrop-6.txt`). Workaround
  `munmap_shim.so` (no-op munmap via LD_PRELOAD; region leaks): 6/6 pass
  (`logs/db1/cfdrop-6-shim.txt`). All results below use the shim.
* **T3 gettid() is the same for concurrently alive model threads** (`gettid.cc`): two threads alive at
  the same time get equal `gettid()` (pthread_self differs); 3/3 executions abort. RocksDB's
  `PosixEnv::GetThreadID()` uses gettid, so `LockWAL()` owner tracking sees every thread as the owner:
  `DBWriteTest.LockWALConcurrentRecursive/*` fails in 60/60 executions with "Likely deadlock as the same
  thread called LockWAL()". Workaround `gettid_shim.so` (gettid derived from pthread_self):
  60/60 pass (59 with output, see T6).
* **T4 timed waits expire before their deadline.** (a) `timedwait3.cc`: a single unsignalled 20 ms
  `pthread_cond_timedwait` (another thread alive) returns ETIMEDOUT after < 20 ms of wall time in
  97/100 executions. (b) `timedwait2.cc`: main waits on a condvar with
  a 30 s deadline; the other thread first does a 50 ms timed wait that nobody signals, then signals
  main. When both threads are blocked the model fires main's 30 s timeout (46/100 executions, after
  0–7 ms of wall time) instead of the 50 ms one; natively never. (With only one timed waiter
  — `timedwait.cc` — 0/200.) This explains the `ASSERT_FALSE(cv.TimedWait(now + 30 s))` failures in
  `db_write_buffer_manager_test` (see F-list) and probably the other DB-level assertion failures.
* T5 (known, brpc T7): some executions' captured output is NUL bytes (missing `[ OK ]` lines in a few
  summaries, e.g. 1/20 `AtomicFlushRefreshesWBMAccountingOnce`), not counted as failures.

## What remains

* Re-run the DB-level suites after T1/T4 fixes (most reports should disappear); more executions for
  the DB-level cases (only 20 each so far: ~1 s per execution).
* Classify R2 (snapshot list) with a write-side stack (gdb).
* `write_prepared_txn_db.cc` (§3.3 #3): `write_prepared_transaction_test` has multi-threaded cases;
  not built yet.

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T1 function-local statics: **FIXED (6919b54)**: `static_local.cc` 100/100, 0 races.
* T2 munmap keeps model state: **FIXED (6919b54)**: `mmap_reuse.cc` 3/3 `loaded 0`; `munmap_shim.so` no longer needed.
* T3 gettid shared: **FIXED (6919b54)**: `gettid.cc` 3/3 distinct tids; `gettid_shim.so` no longer needed.
* T4 timed waits expire early: **FIXED (6919b54)**: `timedwait3.cc` 100/100 `elapsed >=20ms`, `timedwait2.cc` 100/100 `timeouts 0`.
* T5 NUL output: **not rechecked** (no repro).
