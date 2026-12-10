#!/bin/bash
# Runs the six multithreaded pool tests (reduced sizes) under C11Tester, N execs each.
N=${1:-500}
cd /home/bdemsky/mc/benchmarks/scripts/brpc
for t in ResourcePoolTest.get_and_return_int_multiple_threads ObjectPoolTest.get_and_return_int_multiple_threads ObjectPoolTest.describe_while_creating_objects ObjectPoolIdleTest.concurrent_borrow_return_and_process ResourcePoolTest.free_chunk_count_tracks_push_and_pop ObjectPoolTest.free_chunk_count_tracks_push_and_pop; do
  ./run.sh c11 test_butil $t $N 1800 > logs/v2-$t.txt 2>&1
  echo "=== $t: $(grep -c '^\[  PASSED  \]' logs/v2-$t.txt) passed, $(grep -c 'FAILED\|Failure' logs/v2-$t.txt) failure lines, $(grep -c 'Data race detected' logs/v2-$t.txt) race reports; $(grep 'Total exec' logs/v2-$t.txt); $(grep wall logs/v2-$t.txt)"
done
