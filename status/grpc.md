# L4 gRPC (grpc/grpc, C-core) — bring-up status

* Pinned SHA: `5195bfdd0b11c9fd922ec0608421507af2317912` (shallow fetch) in `src/grpc`; submodules
  fetched shallow at their pinned commits (all except `bloaty`, `opentelemetry-cpp`).
* Top atomic files (CSV `top_atomic_files`): `src/core/lib/promise/mpsc.cc`,
  `src/core/channelz/channelz.cc`, `src/core/lib/resource_quota/memory_quota.cc` (then
  `telemetry/stats_data.*`, `include/grpcpp/support/server_callback.h`). §3.3 (`detail_top_files`):
  `mpsc.cc`, `server_callback.h`, `surface/completion_queue.cc`, `posix_engine/lockfree_event.cc`.
* Tool: lib-next (libmodel 0617f6d, CDSPass 2887a9e); runs use `LD_LIBRARY_PATH=…/lib-next`, the
  `ldd` line at the top of every run log shows `lib-next/libmodel.so`.
* Status: **builds (native + instrumented) and runs** for the Mpsc and MemoryQuota tests;
  CompletionQueue test also runs. No program findings (the CQ test fails only through T4).

## Build (scripts in `scripts/grpc/`)

```
scripts/grpc/reduce_sizes.sh            # size reductions (diff in reduce_sizes.diff), idempotent
bin/dk scripts/grpc/build.sh native party_mpsc_test memory_quota_stress_test channelz_test completion_queue_threading_test
bin/dk scripts/grpc/build.sh c11    party_mpsc_test memory_quota_stress_test
bin/dk scripts/grpc/build.sh c11    completion_queue_threading_test
```
`build.sh` = CMake/Ninja, Debug, `-DgRPC_BUILD_TESTS=ON -DgRPC_DOWNLOAD_ARCHIVES=OFF`, all third-party
deps from the submodules ("module" providers: abseil, protobuf, re2, c-ares, zlib, BoringSSL,
googletest, benchmark), language plugins other than C++ off, `-DOPENSSL_NO_ASM` (BoringSSL assembly
would bypass instrumentation); `JOBS` default 6; c11 = `bin/cc`/`bin/c++` with lib-next. Rerunnable.
* Everything (abseil, protobuf, BoringSSL, gRPC) is instrumented, including `protoc` and
  `grpc_cpp_plugin`, which run at build time under libmodel without problems.
* No plugin crash, no `C11TESTER_PLAIN_SKIP`/`C11TESTER_NATIVE`.
* `party_mpsc_test` and `memory_quota_stress_test` need only `grpc_unsecure` (962 ninja steps
  instrumented); the CQ test needs the secure `grpc` + BoringSSL (built separately). `channelz_test`
  (single-threaded, see below) was built natively only.
* Disk: 7.7 GB.

## Workload (protocol option (a), counts reduced only; `reduce_sizes.diff`)

| Component (file) | Test | Reduction |
|---|---|---|
| `Mpsc` sender/receiver queue (`mpsc.cc`) on promise `Party`s and the default EventEngine | `party_mpsc_test`, all 18 cases (`MpscManySendersManyPartyIntegrationStressTest/*`, `ManySendersSeeCloseStressTest/*`) | payloads per sender 2000 → 4; sender threads 31 → 2 and 15+15 → 1+1; release batch 50/1000 → 2/4; the close test's receiver count 10000 → 8 |
| `MemoryQuota` / `MemoryAllocator` / reclaimer queue (`memory_quota.cc`) | `memory_quota_stress_test` MainTest | 16 quotas × 20 allocators, 8 s → 2 × 1, 0 s (5 threads: 2 resizers + 3 reclamation-pass allocators, each loops until `done_`) |
| CompletionQueue (`completion_queue.cc`, §3.3) | `completion_queue_threading_test` MainTest | events per producer 10000 → 3; (1,10),(10,1),(10,10) producer/consumer sets → (1,2),(2,1),(2,2); `test_too_many_plucks` keeps its 6 pluckers (library constant) |
| channelz (`channelz.cc`) | — | the project's `channelz_test`/`channelz_registry_test` are single-threaded; a multi-threaded workload would need option (b) (several threads updating one `CallCounter`/`ChannelNode` while another renders JSON) |

`lockfree_event.cc` (§3.3) has gtest tests but they are POSIX-poller tests (`event_poller_posix_test`);
not tried.

Run: `scripts/grpc/run.sh c11|native BINARY 'Suite.Case' EXECS TIMEOUT` (same as RocksDB's: memory-capped
container, `-v1`, preloads `scripts/rocksdb/munmap_shim.so`, see RocksDB T2);
`scripts/grpc/run_cases.sh BINARY EXECS TIMEOUT LOGDIR CASE...`; `bin/dk scripts/grpc/classify.sh
src/grpc/build-c11 LOG...`. Logs in `scripts/grpc/logs/`.

## Results

No model crash, hang or `[BUG]` execution. Totals below: **16,500 executions**.

| Campaign (logs) | Cases | Execs | Instr. s/exec | Native s/run | Test failures | Race reports |
|---|---|---|---|---|---|---|
| Mpsc on Parties (`logs/party400`) | 18 | 7,200 (400 each) | 0.52 | 0.034 | 0 | 0 |
| same, earlier (`logs/party100` 9 cases, `logs/partyclose100` 9 reduced SeeClose cases) | 18 | 1,800 | 0.72 / 0.59 | 0.047 / 0.033 | 0 | 0 |
| MemoryQuota stress (`logs/mq5000`, `logs/mq500`) | 1 | 5,500 | 0.046 / 0.082 | 0.032 / 0.018 | 0 | 0 |
| CompletionQueue threading (`logs/cq2000`) | 1 | 2,000 | 0.32 | 2.05 (sleep-paced) | 143 execs (G1) | 22 reports in 4 executions, all failing ones (G1) |

Findings:
* **G1 CompletionQueue test failures = early timed-wait expiry (T4).** All 270 failure lines are
  `gpr_event_wait(..., ten_seconds_time())` returning false (completion_queue_threading_test.cc:158,
  167, 189, 195, 258, 273) after ~150 ms of wall time: the model's timed wait expires long before the
  10 s deadline (RocksDB T4, `timedwait3.cc`). After such a failure the test tears down (gtest
  `TestPartResult` strings, `gpr_event`s on the stack, epoll set) while producer/consumer threads still
  run; the 22 race reports (sync.cc:73/78 `gpr_event_wait`, posix/thd.cc:145, ev_epoll1_linux.cc:133
  /1206, gtest/libstdc++ destructors) occur only in 4 executions, all of them failing ones. Not program
  bugs. Repro: `scripts/grpc/run.sh c11 completion_queue_threading_test CompletionQueueThreadingTest.MainTest 200 1800`.
* Mpsc (`mpsc.cc`) and MemoryQuota (`memory_quota.cc`): nothing reported.

## Tool problems

None specific to gRPC. The general ones found on RocksDB (status/rocksdb.md T1–T4: function-local
statics, munmap, gettid, early timed-wait expiry) apply; none produced a report or failure here.
The first, unreduced `ManySendersSeeCloseStressTest` (receiver count 10000) took ~20 s per execution
(35 executions, all passed, log `logs/party100/…SeeClose…Q1_U0_B2_T0.txt`); that count is now reduced.

## What remains

* channelz (`channelz.cc`, top-2): needs an option (b) harness (the project's tests are single-threaded).
* `lockfree_event.cc` (§3.3): not tried (POSIX poller tests).
* CQ test is limited by T4 (7% of executions fail early); rerun when timed waits honour deadlines.
* `server_callback.h` (§3.3): only exercised by end-to-end C++ tests (servers, sockets); not attempted.
