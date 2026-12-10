#!/bin/bash
# Protocol (a) size reduction: counts only (threads, payloads, iterations).
# Idempotent; writes the diff to scripts/grpc/reduce_sizes.diff.
S=/home/bdemsky/mc/benchmarks/src/grpc
cd $S
F=test/core/promise/party_mpsc_test.cc
sed -i -e 's/constexpr int kMpscNumPayloads = 2000;/constexpr int kMpscNumPayloads = 4;/' \
  -e '/::testing::Values(TestParams/,/TestParams{31 \* kMpscNumPayloads, 15, 15, 1000}),/{s/, 31, 0,/, 2, 0,/g; s/, 0, 31,/, 0, 2,/g; s/, 15, 15,/, 1, 1,/g; s/, 50}/, 2}/g; s/, 1000}/, 4}/g; s/31 \* kMpscNumPayloads/2 * kMpscNumPayloads/g}' $F
# ManySendersSeeCloseStressTest: the receiver closes after 10000 messages -> 8
sed -i 's/^                10000,$/                8,/' $F
F=test/core/resource_quota/memory_quota_stress_test.cc
sed -i 's/grpc_core::StressTest(16, 20).Run(8);/grpc_core::StressTest(2, 1).Run(0);/' $F
F=test/core/surface/completion_queue_threading_test.cc
sed -i -e 's/#define TEST_THREAD_EVENTS 10000/#define TEST_THREAD_EVENTS 3/' \
  -e 's/test_threading(1, 10);/test_threading(1, 2);/' -e 's/test_threading(10, 1);/test_threading(2, 1);/' \
  -e 's/test_threading(10, 10);/test_threading(2, 2);/' $F
git diff > /home/bdemsky/mc/benchmarks/scripts/grpc/reduce_sizes.diff
