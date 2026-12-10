#!/bin/bash
# Classification pass: 3 executions per case, 90 s cap, 24 GB memory cap (run.sh).
R=/home/bdemsky/mc/benchmarks/scripts/yugabyte/run.sh
for c in $(cat /home/bdemsky/mc/benchmarks/scripts/yugabyte/logtest-cases.txt); do
  TAG=b2 $R c11 tests-consensus/log-test $c 3 90
done
TAG=b2 $R c11 tests-consensus/mt-log-test MultiThreadedLogTest.TestAppends 3 90 --num_writer_threads=2 --num_batches_per_thread=5
for c in TabletPeerTest.TestLogAnchorsAndGC TabletPeerTest.TestActiveOperationPreventsLogGC TabletPeerTest.TestRollLogAfterTabletPeerShutdown; do
  TAG=b2 $R c11 tests-tablet/tablet_peer-test $c 3 90
done
