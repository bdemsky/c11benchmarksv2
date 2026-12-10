#!/bin/bash
# Native baseline: each case 3 times (gtest_repeat via run.sh EXECS), same args as c11 batch2.
R=/home/bdemsky/mc/benchmarks/scripts/yugabyte/run.sh
for c in $(cat /home/bdemsky/mc/benchmarks/scripts/yugabyte/logtest-cases.txt); do
  TAG=n $R native tests-consensus/log-test $c 3 300
done
TAG=n $R native tests-consensus/mt-log-test MultiThreadedLogTest.TestAppends 3 300 --num_writer_threads=2 --num_batches_per_thread=5
for c in TabletPeerTest.TestLogAnchorsAndGC TabletPeerTest.TestActiveOperationPreventsLogGC TabletPeerTest.TestRollLogAfterTabletPeerShutdown; do
  TAG=n $R native tests-tablet/tablet_peer-test $c 3 300
done
