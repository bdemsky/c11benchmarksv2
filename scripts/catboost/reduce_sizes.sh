#!/bin/bash
# Protocol (a) size reductions (thread and iteration counts only) for the
# CatBoost component tests.  Rerunnable: restores the pinned files first.
# The resulting diff is saved to scripts/catboost/reduce_sizes.diff.
set -e
S=/home/bdemsky/mc/benchmarks/src/catboost
cd $S
F="util/thread/lfqueue_ut.cpp util/thread/lfstack_ut.cpp library/cpp/threading/future/future_mt_ut.cpp library/cpp/threading/chunk_queue/benchmark/queue_benchmark.cpp"
git checkout -- $F
# lfqueue_ut DequeueAllRunner: 4 threads x 10000 enqueues -> 2 x 4
sed -i 's/size_t threadsNum = 4;/size_t threadsNum = 2;/; s/size_t enqueuesPerThread = 10.000;/size_t enqueuesPerThread = 4;/' util/thread/lfqueue_ut.cpp
# lfstack_ut TDequeueAllTester: 4 enq + 3 deq threads x 100000 -> 2 + 2 x 4; TMultiThreadTester 10 threads -> 2
sed -i 's/: EnqueueThreads(4)/: EnqueueThreads(2)/; s/DequeueThreads(SingleConsumer ? 1 : 3)/DequeueThreads(SingleConsumer ? 1 : 2)/; s/EnqueuesPerThread(100000)/EnqueuesPerThread(4)/; s/: Threads(10)/: Threads(2)/; s/OperationsPerThread(100000)/OperationsPerThread(4)/' util/thread/lfstack_ut.cpp
# future_mt_ut RunWaitTest: pool of 8 -> 3 threads; numPromises 1..4 -> 1..2; 64K loop iterations -> 2
sed -i 's/pool->Start(8);/pool->Start(3);/; s/xrange(1, 5)/xrange(1, 3)/; s/xrange(1024 \* 64)/xrange(2)/' library/cpp/threading/future/future_mt_ut.cpp
# queue_benchmark: producers/consumers (4,16,8) -> 2, elements 4096/16384 -> 8/16
sed -i 's/Args({16, 1, /Args({2, 1, /g; s/Args({4, 1, /Args({2, 1, /g; s/Args({4, 4, /Args({2, 2, /g; s/Args({8, 8, /Args({2, 2, /g; s/, 4096})/, 8})/g; s/, 16384})/, 16})/g' library/cpp/threading/chunk_queue/benchmark/queue_benchmark.cpp
git diff -- $F > /home/bdemsky/mc/benchmarks/scripts/catboost/reduce_sizes.diff
git diff --stat -- $F
