#!/bin/bash
# ThreadPoolPerfTest (reduced sizes) under C11Tester, own cwd (T3). WorkStealing (/1) is
# excluded: it aborts natively at 1 thread (see status/arangodb.md F2).
R=/home/bdemsky/mc/benchmarks/scripts/arangodb/run.sh
export RUNDIR=/home/bdemsky/mc/benchmarks/src/arangodb/run-perf
for t in ${LF_CASES:-spawn_work ping_pong_no_work ping_pong_deterministic_work ping_pong_random_work}; do
  TAG=p $R c11 arangodb_schedulerperftest "ThreadPoolPerfTest/0.$t" 200 3000
done
for t in spawn_work ping_pong_no_work ping_pong_deterministic_work ping_pong_random_work; do
  TAG=p $R c11 arangodb_schedulerperftest "ThreadPoolPerfTest/2.$t" 30 3000
done
