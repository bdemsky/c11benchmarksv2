# Subject: an RPC framework's threading and memory-pool internals

The source tree in `src/` is a C++ RPC framework with its own M:N thread
library (`src/bthread/`), base library (`src/butil/`) and RPC layer
(`src/brpc/`). The workloads exercise these concurrent components:

| Component | Files |
|---|---|
| Work-stealing deque used by the scheduler (`WorkStealingQueue`) | `src/bthread/work_stealing_queue.h` |
| Resource pool and object pool (per-thread caches, global free chunks) | `src/butil/resource_pool_inl.h`, `src/butil/object_pool_inl.h` |
| Execution queue (MPSC task queue executed by one bthread at a time) | `src/bthread/execution_queue.cpp`, `execution_queue_inl.h` |
| Socket write queue (wait-free write request list, writer hand-off) | `src/brpc/socket.cpp` (`Socket::Write`, `IsWriteComplete`) |

The workloads are the project's own unit tests. Thread and iteration counts
of some tests have been reduced so that one execution is short, and the
work-stealing test also checks that no value is returned twice.

## Workloads

Each workload is one gtest binary with a filter (`harness/workloads.tsv`).
`harness/run.sh <build dir> [workload...]` runs them (all by default) one after
the other. Under C11Tester every execution reruns the test from the start, and
`-x N` applies to each workload.

| Name | Binary and filter | What it checks |
|---|---|---|
| `wsq` | `bthread_work_stealing_queue_unittest --gtest_filter=WSQTest.sanity` | 1 pusher, 1 popper (both under a mutex, as the scheduler does) and 2 stealers on a queue of capacity 4; 16 values. Every value must come out exactly once. |
| `rpool` | `test_butil --gtest_filter=ResourcePoolTest.get_and_return_int_multiple_threads` | 2 threads get resources while 2 return them through the global free-chunk list; the test checks the ids. |
| `opool` | `test_butil --gtest_filter=ObjectPoolTest.get_and_return_int_multiple_threads:ObjectPoolIdleTest.concurrent_borrow_return_and_process` | The same for the object pool, plus concurrent borrow/return with idle-chunk processing. |
| `execq` | `bthread_execution_queue_unittest --gtest_filter=ExecutionQueueTest.single_thread:ExecutionQueueTest.idle_owner_handoff` | Tasks submitted from other threads are all executed, in order; the executing role is handed over when the queue goes idle. |
| `sockwq` | `brpc_socket_unittest --gtest_filter=SocketTest.idle_writer_handoff` | Concurrent `Socket::Write` calls: the write-queue owner role is handed over correctly when the queue drains. |

All workloads pass natively. A failure shows up as a gtest `[  FAILED  ]`
line, a `CHECK` failure, a crash or a hang.

Note: the framework starts background threads (statistics sampler, bthread
workers). On some workloads C11Tester reports data races that involve them or
the logging code. Judge each report on its own merits.

The summary line `Number of buggy executions` counts assertion failures (the
workloads run with `--gtest_break_on_failure`, so a failed `ASSERT` traps),
crashes and deadlocks; data races are listed but do not make an execution buggy,
so read the race reports too.
