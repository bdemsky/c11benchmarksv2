# L1 Mooncake (kvcache-ai/Mooncake) — bring-up status

* Pinned SHA: `90368daacca4e411094949c22b292683acb5bbc0` in `src/mooncake` (submodule `extern/pybind11`;
  `yalantinglibs` fetched by CMake FetchContent). Disk 5.1 GB (both trees).
* Top atomic files (CSV): `mooncake-store/src/storage_backend.cpp`,
  `mooncake-transfer-engine/src/transport/efa_transport/efa_context.cpp`,
  `mooncake-transfer-engine/src/transport/rdma_transport/worker_pool.cpp`.
* Tool: lib-next; runs use `LD_LIBRARY_PATH=…/lib-next`, the `ldd` line at the top of each log shows
  `lib-next/libmodel.so`.
* Status: **builds (native + instrumented) and runs**. One new tool problem (T6, rwlock initializer
  from an uninstrumented library: livelock + OOM before `main`), worked around with a preload shim.
  Findings: none besides T1 artifacts.

## Build (scripts in `scripts/mooncake/`)

```
python3 scripts/mooncake/reduce_sizes.py      # size reductions (reduce_sizes.diff), idempotent
bin/dk scripts/mooncake/build.sh native storage_backend_test worker_pool_rail_state_test multi_transport_batch_test hot_standby_service_test
bin/dk scripts/mooncake/build.sh c11    (same targets)
```
CMake/Ninja, Debug, `-DBUILD_UNIT_TESTS=ON`, examples/benchmarks/Rust store/CUDA/etcd/redis off, HTTP
and TCP metadata on, `JOBS` default 6, c11 = `bin/cc`/`bin/c++` with lib-next. Two source-free
workarounds (both native and c11, unrelated to the tool):
* `-DFMT_CONSTEVAL=`: the system fmt 10.1 (header-only, used by ylt easylog) fails clang-21's
  consteval checks in `FMT_STRING`.
* `extra_flags.cmake` via `CMAKE_PROJECT_INCLUDE` adds `-Wno-error=thread-safety`: the project's
  `-Werror=thread-safety` rejects `mooncake-store/src/local_ssd/manager.cpp:289,294` with clang-21.

No plugin crash, no `C11TESTER_PLAIN_SKIP`/`C11TESTER_NATIVE`. Instrumented compile of
`master_client.cpp` takes ~25 min (native 2 min); everything else is normal.

## Workload (protocol option (a): the project's gtest cases, counts reduced)

| Component (file) | Test cases | Reduction (`reduce_sizes.diff`) |
|---|---|---|
| `BucketIdGenerator`, `OffsetAllocatorStorageBackend`, `BucketStorageBackend` (`storage_backend.cpp`) | `storage_backend_test`: Concurrency_UniquenessAndNoDuplicates, OffsetAllocatorStorageBackend_Concurrency, _LockStripingNoReuseAfterFree, _Eviction_ConcurrentReadSafety, BucketStorageBackend_ConcurrentReadsNoBlocking, _DeleteBucketWaitsForInflightReads, _DeleteBucketConcurrentReadersComplete, _ConcurrentReadWriteDelete (`sb_cases.txt`) | 4 threads × 1000 → 2 × 3; 4 × 10 → 2 × 2 (twice); 4 readers → 2 |
| RDMA `WorkerPool` rail state / circuit breaker (`worker_pool.cpp`, fake verbs, no device) | `worker_pool_rail_state_test`, all 27 cases | none |
| `MultiTransport` batch routing (transfer engine) | `multi_transport_batch_test`, all 5 cases | none |
| Store `HotStandbyService` replication loop / promotion | `hot_standby_service_test`, all 42 cases (7 skip natively: need etcd) | none |

Not covered: `efa_context.cpp` (needs EFA hardware, no fake); `RemoveFileWaitsForStoreInWriteCriticalSection`
(blocks a model thread in `write()` on a full FIFO, so the whole process blocks; dropped, an inherent
limit of running real blocking syscalls in a model thread); `OffsetAllocatorReadPath_ConcurrentEviction_Uring`
(not compiled without liburing).

Run: `scripts/mooncake/run.sh c11|native BIN 'Suite.Case' EXECS TIMEOUT` (BIN relative to the build dir,
e.g. `mooncake-store/tests/storage_backend_test`; memory-capped container; c11 preloads
`rwlock_np_shim.so` (T6) and `scripts/rocksdb/munmap_shim.so` (RocksDB T2)); `run_cases.sh BIN EXECS
TIMEOUT LOGDIR CASE...`; `bin/dk scripts/mooncake/classify.sh <build-c11/dir of BIN> LOG...`.

## Results

Totals: **3,340 executions** in 84 case runs, no model crash, no hang, no `[BUG]` execution (with the
T6 shim). `python3 scripts/rocksdb/summarize.py scripts/mooncake/logs/*/summary.txt`.

| Campaign (logs) | Cases | Execs | Instr. s/exec | Native s/run | Test failures | Race reports |
|---|---|---|---|---|---|---|
| storage backend (`logs/sb100`) | 9 run (8 real + Uring not compiled) | 900 (100 each) | 0.05–0.6 (OffsetAllocator cases ~0.55) | 0.02–3.0 | 0 | 1 case (3 reports), T1 |
| worker pool rail state (`logs/wp50`) | 27 | 1,350 (50 each) | 0.046 | 0.020 | 0 | 0 |
| multi-transport batch (`logs/mt50`) | 5 | 250 (50 each) | 0.030 | 0.016 | 0 | 0 |
| hot standby service (`logs/hs20`) | 42 (7 skip: etcd) | 840 (20 each) | 0.83 | 0.08 | 11 cases, ~166 execs (H1) | 0 |

Native: all cases pass (`logs/native/`).

Findings:
* **Race reports, all T1**: `OffsetAllocatorStorageBackend_Concurrency`, 3 reports in 100 executions,
  read of the function-local static `extend` in `crc32c_detail::ActiveExtend()` (crc32c.h:109, called
  from `OffsetAllocatorStorageBackend::BatchOffloadImpl` → `Crc32c::Extend`). The static is
  initialized under `__cxa_guard`, which the model does not see (RocksDB T1). Not a program race.
* **H1 hot standby test failures = timing artifacts.** All 11 failing cases assert on bounded
  sleep-polling loops (`WaitForState`/`WaitForAppliedSequence`: ≤200 × 5 ms; inline loops ≤100 × 2–10 ms)
  or on `future::wait_for(500 ms)` / `cv.wait_for(2 s)` that expire early (T4):
  hot_standby_service_test.cpp:616, 643 (state FAILED not reached), 849, 996/997, 1057/1059 (applied
  sequence id not reached), 422, 449, 1359 (`wait_for(500ms) != ready`). Under the model `sleep_for`
  takes no time and timed waits expire before their deadline, while the service's replication loop
  waits on its own (real-time) poll/backoff intervals, so the bounded loops end first. All pass natively.
  Repro e.g. `scripts/mooncake/run.sh c11 mooncake-store/tests/hot_standby_service_test
  HotStandbyServiceTest.BatchRecordRetriesTransientBackendFailure 20 1800`.
* No finding in `storage_backend.cpp`, `worker_pool.cpp` rail state, or `MultiTransport` routing.

## Tool problems

* **T6 rwlock statically initialized with `PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP`
  livelocks.** That glibc initializer sets `__flags = 2` at byte offset 48 of `pthread_rwlock_t`, the
  word libmodel's `pthread_rwlock_*` use as lock state, so the first `pthread_rwlock_wrlock` sees the
  lock as held. With one thread the model does not report a deadlock: `rwlock_wait` → `sched_yield`
  loops forever, memory grows by ~1 GB/s until the OOM kill ("execution process killed by signal 9").
  In Mooncake this happens before `main`: `libcurl` → `libgnutls.so.30` constructor (gnulib rwlock)
  → `pthread_rwlock_wrlock` (libmodel). Every Mooncake test binary that links libcurl is affected.
  Repro (`scripts/mooncake/repro/rwlock_np.cc`, 15 lines):
  `bin/dk scripts/mooncake/repro/build_run_np.sh` → native prints `ok`; C11Tester (lib-next, `-x1`)
  hangs until `timeout 10` (exit 124), under `ulimit -v 4000000` it segfaults (exit 139); with the
  shim: 3/3 executions `ok`. Stack (gdb, `scripts/mooncake/gdbsnap.sh`):
  `pthread_rwlock_wrlock (pthread.cc:422) ← libgnutls ← ld.so _dl_init`, CAS on `rw+0x30` expecting 0.
  Workaround: `scripts/mooncake/rwlock_np_shim.c` (preloaded; on the first lock operation on an address
  whose state word is 2, resets it to 0, then calls libmodel's function).
* RocksDB's T1 (function-local statics) shows up here (see Results); T2 shim applied preventively.
* Blocking syscalls in model threads (FIFO `write`) block the whole process — known limitation, not new.

## What remains

* `efa_context.cpp` (top-2 file) needs EFA hardware/libfabric; untested.
* `worker_pool.cpp`: only the rail-state/circuit-breaker logic is exercised (fake verbs); the RDMA
  submit/poll worker threads need a device.
* Larger campaigns (only 20–100 executions per case so far); hot standby needs the T4 behaviour fixed
  (or longer polling bounds) to be useful.
* `RemoveFileWaitsForStoreInWriteCriticalSection` cannot run (blocking FIFO write).

## Tool recheck on lib-next 6919b54 (2026-12-13)
Repros rebuilt natively with `bin/cc`/`bin/c++` against lib-next (C11TESTER_DIR/CDSPASS_PLUGIN = lib-next), `ulimit -v 8000000`.
* T6 (`PTHREAD_RWLOCK_WRITER_NONRECURSIVE_INITIALIZER_NP` livelock): **FIXED (6919b54)**: `repro/rwlock_np.cc` 3/3 `ok` **without** the shim, so `rwlock_np_shim.so` is no longer needed.
* RocksDB T1/T2/T4 noted here: fixed, see status/rocksdb.md.
