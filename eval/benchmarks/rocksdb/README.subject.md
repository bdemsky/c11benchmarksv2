# Subject: an embedded key-value store's write path and memtable

The source tree in `src/` is a C++ embedded key-value store (LSM tree). The
workloads exercise these concurrent components:

| Component | Files |
|---|---|
| Lock-free concurrent skip list used by the memtable (`InlineSkipList`) | `memtable/inlineskiplist.h` |
| Write group commit: writers queue up, a leader writes for the group, followers wait (`WriteThread`) | `db/write_thread.cc`, `db/write_thread.h` |
| Write buffer manager: memory accounting, flush-initiator registry, background sorter and flush hand-off workers | `memtable/write_buffer_manager.cc` |

The workloads are the project's own unit tests, some with reduced sizes.

## Workloads

Each workload is one gtest binary with a filter (`harness/workloads.tsv`).
`harness/run.sh <build dir> [workload...]` runs them (all by default) one after
the other. Under C11Tester every execution reruns the selected tests from the
start, and `-x N` applies to each workload. Tests that need a directory use
`TEST_TMPDIR` (`run.sh` makes a fresh one per workload).

| Name | Binary and filter | What it checks |
|---|---|---|
| `skip-read` | `inlineskiplist_test --gtest_filter=InlineSkipTest.ConcurrentRead1:InlineSkipTest.ConcurrentRead2` | One writer inserts while a reader thread iterates; every key present when a read starts must be found, keys come out in order (2 rounds × 8 keys). |
| `skip-ins` | `inlineskiplist_test --gtest_filter=InlineSkipTest.ConcurrentInsert2:InlineSkipTest.ConcurrentInsertWithHint2` | Two threads insert concurrently (with and without insertion hints); afterwards every inserted key is present, in order. |
| `wbm` | `write_buffer_manager_test --gtest_filter=WriteBufferManagerTest.DeregistrationWaitsForCachedCandidateReader:BackgroundFlushCycleTest.PolicyChangeDoesNotWaitForBlockedHandoff:WriteBufferManagerTest.FlushPolicyRetiresAndRestartsHandoffWorkers` | Deregistering a flush initiator waits for concurrent readers of it; policy changes and worker restarts while a flush hand-off is in progress. |
| `wthread` | `db_write_test --gtest_filter=DBWriteTestUnparameterized.PipelinedWriteRace:DBWriteTestInstance/DBWriteTest.IOErrorOnWALWritePropagateToWriteThreadFollower/1` | Concurrent writers forming write groups (pipelined writes); a WAL write error must reach every follower of the group. |

All workloads pass natively. A failure shows up as a gtest `[  FAILED  ]`
line, an `assert`, a crash or a hang. The `wthread` workload is much slower
per execution than the others (it opens a database).

The summary line `Number of buggy executions` counts assertion failures (the
workloads run with `--gtest_break_on_failure`, and the build has `assert`s
enabled), crashes and deadlocks; data races are listed separately.
