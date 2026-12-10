#!/bin/bash
# Protocol (a) size reductions (thread and iteration counts only) for the
# ClickHouse MemoryTracker / ProfileEvents gtests.  Rerunnable: restores the
# pinned files first.  Diff saved to scripts/clickhouse/reduce_sizes.diff.
set -e
S=/home/bdemsky/mc/benchmarks/src/clickhouse
cd $S
F="src/Common/tests/gtest_profile_events.cpp src/Common/tests/gtest_per_cpu_memory.cpp src/Common/tests/gtest_overcommit_tracker.cpp"
git checkout -- $F
# ChainAccounts*: 16 threads x 100000 increments -> 2 x 4
sed -i 's/constexpr size_t num_threads = 16;/constexpr size_t num_threads = 2;/; s/constexpr size_t increments_per_thread = 100.000;/constexpr size_t increments_per_thread = 4;/' src/Common/tests/gtest_profile_events.cpp
# ConcurrentAllocFreeAcrossThreadsDoesNotDrift: 8 threads x 128 iterations -> 2 x 4
sed -i 's/constexpr int num_threads = 8;/constexpr int num_threads = 2;/; s/constexpr int iterations = 128;/constexpr int iterations = 4;/' src/Common/tests/gtest_per_cpu_memory.cpp
# OvercommitTracker tests: 5 waiting threads -> 2 (sleeps/wait times unchanged)
# except free_continue_2_test (UserFreeContinue2/GlobalFreeContinue2): its assertion
# need_to_stop == 2 is arithmetic on 5 threads (frees 300 = 3 x 100), so it stays at 5.
awk '/static constexpr size_t THREADS = 5;/ { if (++n <= 5) sub(/THREADS = 5;/, "THREADS = 2;") } { print }' \
  src/Common/tests/gtest_overcommit_tracker.cpp > /tmp/ot.$$ && cat /tmp/ot.$$ > src/Common/tests/gtest_overcommit_tracker.cpp && rm -f /tmp/ot.$$
git diff -- $F > /home/bdemsky/mc/benchmarks/scripts/clickhouse/reduce_sizes.diff
git diff --stat -- $F
