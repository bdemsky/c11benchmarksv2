# Subject: concurrent containers and futures of a C++ utility library

The source tree in `src/` is a large C++ code base. Only a small part of it is
under test here: its concurrency utilities.

| Component | Files |
|---|---|
| Lock-free MPMC queue (`TLockFreeQueue`) | `util/thread/lfqueue.h` |
| Lock-free stack (`TLockFreeStack`) | `util/thread/lfstack.h` |
| Thread pool (`TThreadPool`) | `util/thread/pool.cpp`, `pool.h` |
| Futures and promises (`NThreading::TFuture`, `TPromise`, `WaitAll`, `Async`) | `library/cpp/threading/future/` (state machine in `core/future-inl.h`) |
| Chunked SPSC queue and the queues built on it (`TOneOneQueue`, `TManyManyQueue`, ...) | `library/cpp/threading/chunk_queue/queue.h` |

The tests and the benchmark below come with the project. Their thread and
iteration counts have been reduced so that one execution is short, and the
queue benchmark has been given result checks.

## Workloads

Each workload is one test binary with fixed arguments (`harness/workloads.tsv`).
`harness/run.sh <build dir> [workload...]` runs them (all by default) one after
the other. Under C11Tester every execution reruns the workload from the start, and
`-x N` applies to each workload.

| Name | Binary and arguments | What it checks |
|---|---|---|
| `lfqueue` | `util/thread/ut/util-thread-ut +TLockFreeQueueTests` | Queue unit tests. Two of them are multi-threaded: 2 producers enqueue 4 items each on a thread pool while 1 or 2 consumers call `DequeueAll`; every item must arrive exactly once. |
| `lfstack` | `util/thread/ut/util-thread-ut +TLockFreeStackTests` | Stack unit tests. Multi-threaded: 2 producers and 2 `DequeueAll` consumers; 2 threads mixing `Enqueue`, `Dequeue`, `EnqueueAll`, `DequeueAll` (values must be valid). |
| `future` | `c11-future-ut +TFutureMultiThreadedTest +Async` | `WaitAll`, `WaitAny`, `WaitExceptionOrAll` racing `SetValue`/`SetException` from a 3-thread pool; `Async` results computed on a pool. |
| `cq-mm` | `c11-chunk_queue-bench '--benchmark_filter=^BM_CQ_TManyManyQueue/2/2/8/' --benchmark_min_time=1x` | 2 producers × 8 ints, 2 consumers on `TManyManyQueue`. After the round: item count, checksum and an empty queue (aborts with `queue check failed: ...` otherwise). |
| `cq-11s` | `c11-chunk_queue-bench '--benchmark_filter=^BM_CQ_TOneOneQueue_String/1/1/8/' --benchmark_min_time=1x` | 1 producer, 1 consumer, 8 heap-allocated strings on `TOneOneQueue`; payload and count checked. |
| `lfq-mpmc` | `c11-chunk_queue-bench '--benchmark_filter=^BM_LF_TLockFreeQueue/2/2/8/' --benchmark_min_time=1x` | 2 producers × 8 ints, 2 consumers on `TLockFreeQueue` (`Enqueue`/`Dequeue`); count and checksum checked. |
| `cq-11c` | `c11-chunk_queue-bench '--benchmark_filter=^BM_CQ_TOneOneQueue/1/1/1022/' --benchmark_min_time=1x` | 1 producer, 1 consumer, 1022 ints on `TOneOneQueue`. A chunk holds 1020 ints, so the queue grows by one chunk near the end of the round (and the consumer moves to it); count and checksum checked. This size was added for the benchmark (the project registers only 8 and 16); an execution is about 2000 queue operations. |

All workloads pass natively. A unit-test failure prints the failing
`UNIT_ASSERT`; the benchmark aborts with a `queue check failed:` message.

Every workload's executions end normally (no background threads outlive the
test), so C11Tester's per-execution verdicts are meaningful.
