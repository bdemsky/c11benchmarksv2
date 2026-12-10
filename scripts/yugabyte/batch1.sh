#!/bin/bash
# First pass: 10 executions per case, to see which cases run under the model.
R=/home/bdemsky/mc/benchmarks/scripts/yugabyte/run.sh
for c in LogTest.TestGCWithLogRunning \
         LogTest.ReadReplicatesInRangeDuringConcurrentLogClose LogTest.ConcurrentAllocateSegmentAndRollOver \
         LogTest.CopyToWithConcurrentGc LogTest.TestWaitUntilAllFlushed LogTest.TestSegmentRollover; do
  TAG=b1 $R c11 tests-consensus/log-test $c 10 300
done
TAG=b1 $R c11 tests-consensus/mt-log-test MultiThreadedLogTest.TestAppends 10 300 --num_writer_threads=2 --num_batches_per_thread=5
for c in TabletPeerTest.TestLogAnchorsAndGC TabletPeerTest.TestActiveOperationPreventsLogGC TabletPeerTest.TestRollLogAfterTabletPeerShutdown; do
  TAG=b1 $R c11 tests-tablet/tablet_peer-test $c 10 300
done
